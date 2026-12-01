-- =============================================================
-- E-WALLET DATA RETRIEVAL QUERY PRACTICE
-- Target schema: INITIAL-DESGIN.sql
--
-- Run the schema first, then the population file, then this file.
-- Queries are read-only except for the explicitly labelled
-- temporary-table and stored-procedure examples.
--
-- Amount convention: all *_minor values are piastres.
-- Divide by 100 to display EGP. Example: 12500 = EGP 125.00.
-- =============================================================

USE E_Wallet;

-- =============================================================
-- LEVEL 1: EASY
-- Basic SELECT, WHERE, aliases, ORDER BY, LIMIT and string functions.
-- =============================================================

-- Q01. Display customer accounts only, newest registrations first.
SELECT
    user_id AS customer_id,
    name AS customer_name,
    email AS contact_email,
    status AS account_status,
    created_at AS registered_at
FROM users
WHERE role = 'customer'
ORDER BY created_at DESC;

-- Q02. Show the five most recently created transactions.
SELECT
    transaction_id AS tx_id,
    transaction_type AS tx_type,
    ROUND(amount_minor / 100, 2) AS amount_egp,
    status AS tx_status,
    created_at AS transaction_time
FROM transactions
ORDER BY created_at DESC
LIMIT 5;

-- Q03. Find active users whose names contain the letter 'a'.
SELECT user_id, name, email
FROM users
WHERE status = 'active'
  AND LOWER(name) LIKE '%a%'
ORDER BY name ASC;

-- Q04. Format customer names using string functions.
-- CONCAT, UPPER, LOWER, LENGTH and SUBSTRING are demonstrated.
SELECT
    user_id,
    CONCAT(UPPER(LEFT(name, 1)), LOWER(SUBSTRING(name, 2))) AS formatted_name,
    LENGTH(name) AS name_length,
    LOWER(email) AS normalized_email
FROM users
WHERE role = 'customer'
ORDER BY formatted_name;

-- Q05. Display wallets and their owners.
SELECT
    w.wallet_id AS wallet_number,
    u.name AS owner_name,
    UPPER(w.currency) AS wallet_currency,
    DATE_FORMAT(w.created_at, '%d-%b-%Y') AS wallet_created
FROM wallets AS w
INNER JOIN users AS u ON u.user_id = w.user_id
ORDER BY u.name;

-- Q06. List all unread notifications, most recent first.
SELECT
    notification_id AS notification_no,
    title,
    message,
    created_at
FROM notifications
WHERE is_read = 0
ORDER BY created_at DESC;

-- Q07. Show the number of users in each account status.
SELECT
    status AS account_status,
    COUNT(*) AS number_of_users
FROM users
GROUP BY status
ORDER BY number_of_users DESC;

-- Q08. Show the transaction types currently present in the database.
SELECT DISTINCT transaction_type AS available_transaction_type
FROM transactions
ORDER BY available_transaction_type;


-- =============================================================
-- LEVEL 2: INTERMEDIATE
-- JOINs, GROUP BY, HAVING, CASE, UNION, scalar/correlated subqueries.
-- =============================================================

-- Q09. Calculate each wallet's current balance from the ledger.
-- The ledger is the source of truth; no balance column is stored.
SELECT
    w.wallet_id,
    u.name AS owner,
    ROUND(COALESCE(SUM(le.amount_minor), 0) / 100, 2) AS balance_egp
FROM wallets AS w
JOIN users AS u ON u.user_id = w.user_id
LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
GROUP BY w.wallet_id, u.name
ORDER BY balance_egp DESC;

-- Q10. Count transactions and total transaction value by type.
-- HAVING keeps only transaction types with at least four records.
SELECT
    transaction_type AS tx_type,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amount_minor) / 100, 2) AS total_amount_egp,
    ROUND(AVG(amount_minor) / 100, 2) AS average_amount_egp
FROM transactions
GROUP BY transaction_type
HAVING COUNT(*) >= 4
ORDER BY total_amount_egp DESC;

-- Q11. Summarize wallet activity by owner using conditional aggregation.
SELECT
    u.user_id,
    u.name AS customer_name,
    SUM(CASE WHEN t.transaction_type = 'deposit' THEN 1 ELSE 0 END) AS deposit_count,
    SUM(CASE WHEN t.transaction_type = 'withdrawal' THEN 1 ELSE 0 END) AS withdrawal_count,
    SUM(CASE WHEN t.transaction_type = 'transfer' THEN 1 ELSE 0 END) AS transfer_count
FROM users AS u
JOIN wallets AS w ON w.user_id = u.user_id
LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
LEFT JOIN transactions AS t ON t.transaction_id = le.transaction_id
GROUP BY u.user_id, u.name
ORDER BY u.name;

-- Q12. Classify each wallet balance with a CASE expression.
SELECT
    w.wallet_id,
    u.name AS customer_name,
    ROUND(COALESCE(SUM(le.amount_minor), 0) / 100, 2) AS balance_egp,
    CASE
        WHEN COALESCE(SUM(le.amount_minor), 0) >= 300000 THEN 'High balance'
        WHEN COALESCE(SUM(le.amount_minor), 0) >= 100000 THEN 'Medium balance'
        ELSE 'Low balance'
    END AS balance_category
FROM wallets AS w
JOIN users AS u ON u.user_id = w.user_id
LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
GROUP BY w.wallet_id, u.name
ORDER BY balance_egp DESC;

-- Q13. Find customers whose current balance is greater than the
-- average balance across all wallets (subquery in HAVING).
SELECT
    u.name AS customer_name,
    ROUND(SUM(le.amount_minor) / 100, 2) AS balance_egp
FROM users AS u
JOIN wallets AS w ON w.user_id = u.user_id
JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
GROUP BY u.user_id, u.name
HAVING SUM(le.amount_minor) > (
    SELECT AVG(wallet_balance)
    FROM (
        SELECT SUM(amount_minor) AS wallet_balance
        FROM ledger_entries
        GROUP BY wallet_id
    ) AS wallet_totals
)
ORDER BY balance_egp DESC;

-- Q14. Find transactions larger than the overall average transaction.
SELECT
    transaction_id,
    transaction_type,
    ROUND(amount_minor / 100, 2) AS amount_egp,
    description
FROM transactions
WHERE amount_minor > (SELECT AVG(amount_minor) FROM transactions)
ORDER BY amount_minor DESC;

-- Q15. Use UNION to create a unified activity list for deposits
-- and withdrawals. UNION removes duplicate rows; UNION ALL would retain them.
SELECT
    'DEPOSIT' AS activity,
    transaction_id,
    ROUND(amount_minor / 100, 2) AS amount_egp,
    created_at
FROM transactions
WHERE transaction_type = 'deposit'
UNION
SELECT
    'WITHDRAWAL' AS activity,
    transaction_id,
    ROUND(amount_minor / 100, 2) AS amount_egp,
    created_at
FROM transactions
WHERE transaction_type = 'withdrawal'
ORDER BY created_at;

-- Q16. List every transfer with sender and receiver names.
-- The negative ledger row identifies the sender; the positive row the receiver.
SELECT
    t.transaction_id AS transfer_id,
    sender.name AS sender_name,
    receiver.name AS receiver_name,
    ROUND(t.amount_minor / 100, 2) AS transfer_amount_egp,
    t.created_at
FROM transactions AS t
JOIN ledger_entries AS sender_entry
  ON sender_entry.transaction_id = t.transaction_id
 AND sender_entry.amount_minor < 0
JOIN wallets AS sender_wallet ON sender_wallet.wallet_id = sender_entry.wallet_id
JOIN users AS sender ON sender.user_id = sender_wallet.user_id
JOIN ledger_entries AS receiver_entry
  ON receiver_entry.transaction_id = t.transaction_id
 AND receiver_entry.amount_minor > 0
JOIN wallets AS receiver_wallet ON receiver_wallet.wallet_id = receiver_entry.wallet_id
JOIN users AS receiver ON receiver.user_id = receiver_wallet.user_id
WHERE t.transaction_type = 'transfer'
ORDER BY t.created_at;

-- Q17. Find customers who have never made or received a ledger entry.
SELECT
    u.user_id,
    u.name AS customer_name
FROM users AS u
JOIN wallets AS w ON w.user_id = u.user_id
WHERE NOT EXISTS (
    SELECT 1
    FROM ledger_entries AS le
    WHERE le.wallet_id = w.wallet_id
)
ORDER BY u.name;

-- Q18. Show each transaction and whether it has a reversal.
SELECT
    t.transaction_id,
    t.transaction_type,
    ROUND(t.amount_minor / 100, 2) AS amount_egp,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM transactions AS reversal
            WHERE reversal.reversal_of_transaction_id = t.transaction_id
        ) THEN 'Reversed'
        ELSE 'Not reversed'
    END AS reversal_status
FROM transactions AS t
ORDER BY t.transaction_id;


-- =============================================================
-- LEVEL 3: COMPLEX
-- Multi-table aggregation, window functions, CTEs and analytics.
-- =============================================================

-- Q19. Rank wallets by balance using ROW_NUMBER, RANK and DENSE_RANK.
WITH wallet_balances AS (
    SELECT
        w.wallet_id,
        u.name AS customer_name,
        SUM(le.amount_minor) AS balance_minor
    FROM wallets AS w
    JOIN users AS u ON u.user_id = w.user_id
    LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
    GROUP BY w.wallet_id, u.name
)
SELECT
    wallet_id,
    customer_name,
    ROUND(balance_minor / 100, 2) AS balance_egp,
    ROW_NUMBER() OVER (ORDER BY balance_minor DESC) AS row_num,
    RANK() OVER (ORDER BY balance_minor DESC) AS balance_rank,
    DENSE_RANK() OVER (ORDER BY balance_minor DESC) AS dense_balance_rank
FROM wallet_balances
ORDER BY balance_rank, customer_name;

-- Q20. Calculate a running ledger balance for every wallet.
-- The running sum is ordered chronologically within each wallet.
SELECT
    w.wallet_id,
    u.name AS customer_name,
    le.entry_id,
    le.created_at,
    t.transaction_type,
    ROUND(le.amount_minor / 100, 2) AS movement_egp,
    ROUND(
        SUM(le.amount_minor) OVER (
            PARTITION BY le.wallet_id
            ORDER BY le.created_at, le.entry_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) / 100, 2
    ) AS running_balance_egp
FROM ledger_entries AS le
JOIN wallets AS w ON w.wallet_id = le.wallet_id
JOIN users AS u ON u.user_id = w.user_id
JOIN transactions AS t ON t.transaction_id = le.transaction_id
ORDER BY w.wallet_id, le.created_at, le.entry_id;

-- Q21. Show each transaction alongside the previous transaction
-- amount for the same transaction type using LAG.
SELECT
    transaction_id,
    transaction_type,
    ROUND(amount_minor / 100, 2) AS amount_egp,
    LAG(ROUND(amount_minor / 100, 2)) OVER (
        PARTITION BY transaction_type
        ORDER BY created_at, transaction_id
    ) AS previous_same_type_amount_egp
FROM transactions
ORDER BY transaction_type, created_at;

-- Q22. Compare each customer's transaction value with the average
-- transaction value of all customers using a CTE and window average.
WITH customer_activity AS (
    SELECT
        u.user_id,
        u.name AS customer_name,
        SUM(t.amount_minor) AS total_tx_minor,
        COUNT(DISTINCT t.transaction_id) AS tx_count
    FROM users AS u
    JOIN wallets AS w ON w.user_id = u.user_id
    JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
    JOIN transactions AS t ON t.transaction_id = le.transaction_id
    GROUP BY u.user_id, u.name
)
SELECT
    customer_name,
    tx_count,
    ROUND(total_tx_minor / 100, 2) AS total_associated_tx_egp,
    ROUND(AVG(total_tx_minor) OVER () / 100, 2) AS average_customer_activity_egp
FROM customer_activity
ORDER BY total_tx_minor DESC;

-- Q23. Monthly transaction totals by type using a CTE.
WITH monthly_type_totals AS (
    SELECT
        DATE_FORMAT(created_at, '%Y-%m') AS tx_month,
        transaction_type,
        COUNT(*) AS tx_count,
        SUM(amount_minor) AS total_minor
    FROM transactions
    GROUP BY DATE_FORMAT(created_at, '%Y-%m'), transaction_type
)
SELECT
    tx_month,
    transaction_type,
    tx_count,
    ROUND(total_minor / 100, 2) AS total_egp
FROM monthly_type_totals
ORDER BY tx_month, total_minor DESC;

-- Q24. Identify the top two transactions per transaction type.
-- The CTE calculates a rank, and the outer query filters it.
WITH ranked_transactions AS (
    SELECT
        transaction_id,
        transaction_type,
        amount_minor,
        created_at,
        ROW_NUMBER() OVER (
            PARTITION BY transaction_type
            ORDER BY amount_minor DESC, created_at
        ) AS type_position
    FROM transactions
)
SELECT
    transaction_id,
    transaction_type,
    ROUND(amount_minor / 100, 2) AS amount_egp,
    type_position
FROM ranked_transactions
WHERE type_position <= 2
ORDER BY transaction_type, type_position;

-- Q25. For every user, calculate incoming and outgoing transfer totals.
-- This CTE uses ledger direction to distinguish the two sides of a transfer.
WITH transfer_movements AS (
    SELECT
        w.user_id,
        SUM(CASE WHEN le.amount_minor > 0 THEN le.amount_minor ELSE 0 END) AS incoming_minor,
        SUM(CASE WHEN le.amount_minor < 0 THEN -le.amount_minor ELSE 0 END) AS outgoing_minor
    FROM wallets AS w
    JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
    JOIN transactions AS t ON t.transaction_id = le.transaction_id
    WHERE t.transaction_type = 'transfer'
    GROUP BY w.user_id
)
SELECT
    u.name AS customer_name,
    ROUND(COALESCE(tm.incoming_minor, 0) / 100, 2) AS incoming_transfers_egp,
    ROUND(COALESCE(tm.outgoing_minor, 0) / 100, 2) AS outgoing_transfers_egp,
    ROUND((COALESCE(tm.incoming_minor, 0) - COALESCE(tm.outgoing_minor, 0)) / 100, 2)
        AS net_transfer_flow_egp
FROM users AS u
JOIN wallets AS w ON w.user_id = u.user_id
LEFT JOIN transfer_movements AS tm ON tm.user_id = u.user_id
ORDER BY net_transfer_flow_egp DESC;

-- Q26. Detect transactions whose journal debits and credits do not balance.
-- A correctly balanced transaction returns no rows.
SELECT
    t.transaction_id,
    t.transaction_type,
    SUM(jl.debit_minor) AS total_debits_minor,
    SUM(jl.credit_minor) AS total_credits_minor,
    SUM(jl.debit_minor) - SUM(jl.credit_minor) AS difference_minor
FROM transactions AS t
JOIN journal_lines AS jl ON jl.transaction_id = t.transaction_id
GROUP BY t.transaction_id, t.transaction_type
HAVING SUM(jl.debit_minor) <> SUM(jl.credit_minor)
ORDER BY t.transaction_id;

-- Q27. Detect transfers whose ledger entries do not net to zero.
-- A correctly represented transfer has one negative and one positive
-- entry of equal magnitude, so this query should return no rows.
SELECT
    t.transaction_id,
    COUNT(le.entry_id) AS ledger_line_count,
    SUM(le.amount_minor) AS net_ledger_minor
FROM transactions AS t
JOIN ledger_entries AS le ON le.transaction_id = t.transaction_id
WHERE t.transaction_type = 'transfer'
GROUP BY t.transaction_id
HAVING COUNT(le.entry_id) <> 2 OR SUM(le.amount_minor) <> 0;

-- Q28. Find customers whose outgoing transfers exceed their incoming transfers.
WITH movement_summary AS (
    SELECT
        w.user_id,
        SUM(CASE WHEN le.amount_minor < 0 THEN -le.amount_minor ELSE 0 END) AS sent_minor,
        SUM(CASE WHEN le.amount_minor > 0 THEN le.amount_minor ELSE 0 END) AS received_minor
    FROM wallets AS w
    JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
    JOIN transactions AS t ON t.transaction_id = le.transaction_id
    WHERE t.transaction_type = 'transfer'
    GROUP BY w.user_id
)
SELECT
    u.name AS customer_name,
    ROUND(ms.sent_minor / 100, 2) AS sent_egp,
    ROUND(ms.received_minor / 100, 2) AS received_egp
FROM movement_summary AS ms
JOIN users AS u ON u.user_id = ms.user_id
WHERE ms.sent_minor > ms.received_minor
ORDER BY ms.sent_minor - ms.received_minor DESC;

-- Q29. Find each wallet's first and most recent ledger movement using
-- FIRST_VALUE and LAST_VALUE window functions.
SELECT DISTINCT
    w.wallet_id,
    u.name AS customer_name,
    FIRST_VALUE(le.created_at) OVER (
        PARTITION BY le.wallet_id
        ORDER BY le.created_at, le.entry_id
    ) AS first_movement_at,
    LAST_VALUE(le.created_at) OVER (
        PARTITION BY le.wallet_id
        ORDER BY le.created_at, le.entry_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS latest_movement_at
FROM wallets AS w
JOIN users AS u ON u.user_id = w.user_id
JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
ORDER BY w.wallet_id;

-- Q30. Calculate the percentage contribution of each transaction type
-- to the total recorded transaction amount using a window function.
SELECT
    transaction_type,
    ROUND(SUM(amount_minor) / 100, 2) AS type_total_egp,
    ROUND(
        100 * SUM(amount_minor) / SUM(SUM(amount_minor)) OVER (),
        2
    ) AS percentage_of_total
FROM transactions
GROUP BY transaction_type
ORDER BY percentage_of_total DESC;


-- =============================================================
-- TEMPORARY TABLE EXAMPLES
-- Temporary tables exist only for the current database session.
-- Run Q31 and Q32 in the same connection/session.
-- =============================================================

-- Q31. Build a temporary snapshot of wallet balances for reuse.
DROP TEMPORARY TABLE IF EXISTS tmp_wallet_balances;

CREATE TEMPORARY TABLE tmp_wallet_balances AS
SELECT
    w.wallet_id,
    w.user_id,
    SUM(le.amount_minor) AS balance_minor
FROM wallets AS w
LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
GROUP BY w.wallet_id, w.user_id;

-- Q32. Retrieve customers from the temporary balance snapshot.
SELECT
    u.name AS customer_name,
    ROUND(twb.balance_minor / 100, 2) AS balance_egp
FROM tmp_wallet_balances AS twb
JOIN users AS u ON u.user_id = twb.user_id
WHERE twb.balance_minor >= 100000
ORDER BY twb.balance_minor DESC;

-- Q33. Drop the temporary table when you have finished using it.
DROP TEMPORARY TABLE IF EXISTS tmp_wallet_balances;


-- =============================================================
-- STORED PROCEDURE EXAMPLES
-- MySQL stored procedures are created in the database. These
-- examples are read-only reporting procedures.
-- Run the CREATE PROCEDURE statements once, then CALL them.
-- =============================================================

DELIMITER //

-- Q34. Return a customer's wallet balance.
DROP PROCEDURE IF EXISTS sp_get_wallet_balance//
CREATE PROCEDURE sp_get_wallet_balance(IN p_wallet_id INT)
BEGIN
    SELECT
        w.wallet_id,
        u.name AS customer_name,
        w.currency,
        ROUND(COALESCE(SUM(le.amount_minor), 0) / 100, 2) AS balance_egp
    FROM wallets AS w
    JOIN users AS u ON u.user_id = w.user_id
    LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
    WHERE w.wallet_id = p_wallet_id
    GROUP BY w.wallet_id, u.name, w.currency;
END//

-- Q35. Return transactions in a caller-supplied date range.
DROP PROCEDURE IF EXISTS sp_transactions_in_period//
CREATE PROCEDURE sp_transactions_in_period(
    IN p_start_datetime DATETIME,
    IN p_end_datetime DATETIME
)
BEGIN
    SELECT
        transaction_id,
        transaction_type,
        ROUND(amount_minor / 100, 2) AS amount_egp,
        description,
        created_at
    FROM transactions
    WHERE created_at >= p_start_datetime
      AND created_at < p_end_datetime
    ORDER BY created_at, transaction_id;
END//

DELIMITER ;

-- Q34 usage: wallet 1 belongs to Ahmed in the supplied demo data.
CALL sp_get_wallet_balance(1);

-- Q35 usage: report the November 2026 transaction period.
CALL sp_transactions_in_period('2026-11-01 00:00:00', '2026-12-01 00:00:00');


