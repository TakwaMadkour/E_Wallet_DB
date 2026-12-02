-- =============================================================
-- E-WALLET REPORTING PROCEDURES AND UTILITY FUNCTIONS
-- Target schema: E_Wallet (INITIAL-DESGIN.sql)
-- Currency: EGP; monetary columns are integer piastres/minor units.
--
-- Run order:
--   1. Run INITIAL-DESGIN.sql
--   2. Run ewallet_data_population.sql (optional)
--   3. Run this file.
--
-- Notes:
--   * Procedures return result sets for reports.
--   * Functions return one scalar value and are intended for use in
--     SELECT statements.
--   * Date filters are inclusive. Pass NULL to omit a date boundary.
-- =============================================================

USE E_Wallet;

DELIMITER $$

-- -------------------------------------------------------------
-- FUNCTIONS
-- -------------------------------------------------------------

-- Formats a minor-unit amount as a two-decimal 'EGP ' currency string.
DROP FUNCTION IF EXISTS fn_format_egp$$
CREATE FUNCTION fn_format_egp(p_amount_minor BIGINT)
RETURNS VARCHAR(40)
DETERMINISTIC
NO SQL
BEGIN
    RETURN CONCAT('EGP ', FORMAT(p_amount_minor / 100, 2));
END$$

-- Returns the total minor-unit balance for a wallet from its ledger entries (defaulting to 0).
DROP FUNCTION IF EXISTS fn_wallet_balance$$
CREATE FUNCTION fn_wallet_balance(p_wallet_id INT)
RETURNS BIGINT
READS SQL DATA
BEGIN
    DECLARE v_balance BIGINT DEFAULT 0;

    SELECT COALESCE(SUM(le.amount_minor), 0)
      INTO v_balance
      FROM ledger_entries AS le
     WHERE le.wallet_id = p_wallet_id;

    RETURN v_balance;
END$$

-- Returns the highest wallet ID for a user, or NULL if none exists.
DROP FUNCTION IF EXISTS fn_customer_wallet_id$$
CREATE FUNCTION fn_customer_wallet_id(p_user_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_wallet_id INT DEFAULT NULL;

    SELECT MAX(w.wallet_id)
      INTO v_wallet_id
      FROM wallets AS w
     WHERE w.user_id = p_user_id;

    RETURN v_wallet_id;
END$$

-- Calculates a transfer fee in minor units using basis-point and fixed policy values.
DROP FUNCTION IF EXISTS fn_transfer_fee_minor$$
CREATE FUNCTION fn_transfer_fee_minor(p_amount_minor BIGINT)
RETURNS BIGINT
READS SQL DATA
BEGIN
    DECLARE v_bps BIGINT DEFAULT 0;
    DECLARE v_fixed BIGINT DEFAULT 0;

    SELECT COALESCE(MAX(CASE WHEN policy_key = 'transfer_fee_bps'
                             THEN policy_value END), 0),
           COALESCE(MAX(CASE WHEN policy_key = 'transfer_fee_fixed_minor'
                             THEN policy_value END), 0)
      INTO v_bps, v_fixed
      FROM transaction_policies
     WHERE policy_key IN ('transfer_fee_bps',
                          'transfer_fee_fixed_minor');

    RETURN ROUND((p_amount_minor * v_bps) / 10000) + v_fixed;
END$$

-- Returns the count of distinct transactions recorded in the ledger for a wallet.
DROP FUNCTION IF EXISTS fn_wallet_transaction_count$$
CREATE FUNCTION fn_wallet_transaction_count(p_wallet_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    SELECT COUNT(DISTINCT le.transaction_id)
      INTO v_count
      FROM ledger_entries AS le
     WHERE le.wallet_id = p_wallet_id;

    RETURN v_count;
END$$


-- -------------------------------------------------------------
-- PROCEDURES: WALLETS AND CUSTOMERS
-- -------------------------------------------------------------

DROP PROCEDURE IF EXISTS sp_list_wallets$$
CREATE PROCEDURE sp_list_wallets()
BEGIN
    SELECT
        w.wallet_id AS wallet_number,
        u.user_id,
        u.name AS owner_name,
        u.email,
        u.phone,
        u.status AS customer_status,
        UPPER(w.currency) AS wallet_currency,
        fn_wallet_balance(w.wallet_id) AS balance_minor,
        fn_format_egp(fn_wallet_balance(w.wallet_id)) AS balance_egp,
        DATE_FORMAT(w.created_at, '%d-%b-%Y') AS wallet_created
    FROM wallets AS w
    INNER JOIN users AS u ON u.user_id = w.user_id
    ORDER BY u.name, w.wallet_id;
END$$


DROP PROCEDURE IF EXISTS sp_get_wallet_details$$
CREATE PROCEDURE sp_get_wallet_details(IN p_wallet_id INT)
BEGIN
    SELECT
        w.wallet_id,
        w.user_id,
        u.name AS owner_name,
        u.email,
        u.phone,
        u.status AS customer_status,
        w.currency,
        fn_wallet_balance(w.wallet_id) AS balance_minor,
        fn_format_egp(fn_wallet_balance(w.wallet_id)) AS balance_egp,
        w.created_at AS wallet_created_at,
        fn_wallet_transaction_count(w.wallet_id) AS transaction_count
    FROM wallets AS w
    INNER JOIN users AS u ON u.user_id = w.user_id
    WHERE w.wallet_id = p_wallet_id;
END$$


DROP PROCEDURE IF EXISTS sp_customer_directory$$
CREATE PROCEDURE sp_customer_directory(IN p_status VARCHAR(16))
BEGIN
    SELECT
        u.user_id,
        u.name,
        u.email,
        u.phone,
        u.status,
        w.wallet_id,
        w.currency,
        COALESCE(SUM(le.amount_minor), 0) AS balance_minor,
        fn_format_egp(COALESCE(SUM(le.amount_minor), 0)) AS balance_egp,
        COUNT(DISTINCT le.transaction_id) AS transaction_count,
        u.created_at AS registered_at
    FROM users AS u
    LEFT JOIN wallets AS w ON w.user_id = u.user_id
    LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
    WHERE u.role = 'customer'
      AND (p_status IS NULL OR u.status = p_status)
    GROUP BY u.user_id, u.name, u.email, u.phone, u.status,
             w.wallet_id, w.currency, u.created_at
    ORDER BY u.name;
END$$


DROP PROCEDURE IF EXISTS sp_customer_account_report$$
CREATE PROCEDURE sp_customer_account_report(IN p_user_id INT)
BEGIN
    SELECT
        u.user_id,
        u.name,
        u.email,
        u.phone,
        u.status,
        u.created_at AS registered_at,
        w.wallet_id,
        w.currency,
        COALESCE(SUM(le.amount_minor), 0) AS balance_minor,
        fn_format_egp(COALESCE(SUM(le.amount_minor), 0)) AS balance_egp,
        COUNT(DISTINCT le.transaction_id) AS transaction_count,
        MIN(le.created_at) AS first_wallet_activity,
        MAX(le.created_at) AS last_wallet_activity
    FROM users AS u
    LEFT JOIN wallets AS w ON w.user_id = u.user_id
    LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
    WHERE u.user_id = p_user_id
      AND u.role = 'customer'
    GROUP BY u.user_id, u.name, u.email, u.phone, u.status,
             u.created_at, w.wallet_id, w.currency;
END$$


-- -------------------------------------------------------------
-- PROCEDURES: TRANSACTIONS AND STATEMENTS
-- -------------------------------------------------------------

DROP PROCEDURE IF EXISTS sp_get_transaction_history$$
CREATE PROCEDURE sp_get_transaction_history(
    IN p_wallet_id INT,
    IN p_start_date DATE,
    IN p_end_date DATE,
    IN p_transaction_type VARCHAR(16)
)
BEGIN
    SELECT
        le.entry_id,
        t.transaction_id,
        t.transaction_type,
        t.status,
        t.description,
        le.amount_minor AS wallet_effect_minor,
        fn_format_egp(le.amount_minor) AS wallet_effect_egp,
        SUM(le.amount_minor) OVER (
            PARTITION BY le.wallet_id
            ORDER BY le.created_at, le.entry_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS balance_after_minor,
        fn_format_egp(
            SUM(le.amount_minor) OVER (
                PARTITION BY le.wallet_id
                ORDER BY le.created_at, le.entry_id
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            )
        ) AS balance_after_egp,
        le.created_at
    FROM ledger_entries AS le
    INNER JOIN transactions AS t
        ON t.transaction_id = le.transaction_id
    WHERE le.wallet_id = p_wallet_id
      AND (p_start_date IS NULL OR le.created_at >= p_start_date)
      AND (p_end_date IS NULL OR le.created_at < DATE_ADD(p_end_date, INTERVAL 1 DAY))
      AND (p_transaction_type IS NULL OR t.transaction_type = p_transaction_type)
    ORDER BY le.created_at, le.entry_id;
END$$


DROP PROCEDURE IF EXISTS sp_get_wallet_statement$$
CREATE PROCEDURE sp_get_wallet_statement(
    IN p_wallet_id INT,
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    -- Opening balance includes all entries strictly before p_start_date.
    -- Running balance is calculated from the wallet's full history first,
    -- so the first displayed row includes the correct opening balance.
    SELECT
        statement_rows.entry_id,
        statement_rows.transaction_id,
        statement_rows.transaction_type,
        statement_rows.description,
        statement_rows.created_at,
        statement_rows.amount_minor,
        fn_format_egp(statement_rows.amount_minor) AS amount_egp,
        statement_rows.balance_after_minor,
        fn_format_egp(statement_rows.balance_after_minor) AS balance_after_egp
    FROM (
        SELECT
            le.entry_id,
            le.transaction_id,
            t.transaction_type,
            t.description,
            le.created_at,
            le.amount_minor,
            SUM(le.amount_minor) OVER (
                PARTITION BY le.wallet_id
                ORDER BY le.created_at, le.entry_id
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) AS balance_after_minor
        FROM ledger_entries AS le
        INNER JOIN transactions AS t
            ON t.transaction_id = le.transaction_id
        WHERE le.wallet_id = p_wallet_id
    ) AS statement_rows
    WHERE (p_start_date IS NULL OR statement_rows.created_at >= p_start_date)
      AND (p_end_date IS NULL OR statement_rows.created_at < DATE_ADD(p_end_date, INTERVAL 1 DAY))
    ORDER BY statement_rows.created_at, statement_rows.entry_id;
END$$


DROP PROCEDURE IF EXISTS sp_transaction_details$$
CREATE PROCEDURE sp_transaction_details(IN p_transaction_id INT)
BEGIN
    SELECT
        t.transaction_id,
        t.transaction_type,
        t.amount_minor,
        fn_format_egp(t.amount_minor) AS amount_egp,
        t.status,
        t.description,
        t.idempotency_key,
        t.reversal_of_transaction_id,
        t.created_at,
        le.entry_id,
        le.wallet_id,
        u.name AS wallet_owner,
        le.amount_minor AS wallet_effect_minor,
        fn_format_egp(le.amount_minor) AS wallet_effect_egp
    FROM transactions AS t
    LEFT JOIN ledger_entries AS le
        ON le.transaction_id = t.transaction_id
    LEFT JOIN wallets AS w
        ON w.wallet_id = le.wallet_id
    LEFT JOIN users AS u
        ON u.user_id = w.user_id
    WHERE t.transaction_id = p_transaction_id
    ORDER BY le.entry_id;
END$$


DROP PROCEDURE IF EXISTS sp_transaction_summary_by_period$$
CREATE PROCEDURE sp_transaction_summary_by_period(
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT
        t.transaction_type,
        COUNT(*) AS transaction_count,
        SUM(t.amount_minor) AS total_minor,
        fn_format_egp(SUM(t.amount_minor)) AS total_egp,
        ROUND(AVG(t.amount_minor), 2) AS average_minor
    FROM transactions AS t
    WHERE (p_start_date IS NULL OR t.created_at >= p_start_date)
      AND (p_end_date IS NULL OR t.created_at < DATE_ADD(p_end_date, INTERVAL 1 DAY))
    GROUP BY t.transaction_type
    ORDER BY total_minor DESC;
END$$


DROP PROCEDURE IF EXISTS sp_top_wallet_balances$$
CREATE PROCEDURE sp_top_wallet_balances(IN p_limit INT)
BEGIN
    SELECT
        w.wallet_id,
        u.name AS owner_name,
        COALESCE(SUM(le.amount_minor), 0) AS balance_minor,
        fn_format_egp(COALESCE(SUM(le.amount_minor), 0)) AS balance_egp
    FROM wallets AS w
    INNER JOIN users AS u ON u.user_id = w.user_id
    LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
    GROUP BY w.wallet_id, u.name
    ORDER BY balance_minor DESC, u.name
    LIMIT p_limit;
END$$


-- -------------------------------------------------------------
-- PROCEDURES: JOURNAL AND RECONCILIATION
-- -------------------------------------------------------------

DROP PROCEDURE IF EXISTS sp_get_journal_for_transaction$$
CREATE PROCEDURE sp_get_journal_for_transaction(IN p_transaction_id INT)
BEGIN
    SELECT
        jl.line_id,
        jl.transaction_id,
        jl.account_code,
        jl.account_id,
        jl.debit_minor,
        fn_format_egp(jl.debit_minor) AS debit_egp,
        jl.credit_minor,
        fn_format_egp(jl.credit_minor) AS credit_egp,
        jl.created_at
    FROM journal_lines AS jl
    WHERE jl.transaction_id = p_transaction_id
    ORDER BY jl.line_id;
END$$


DROP PROCEDURE IF EXISTS sp_reconciliation_discrepancies$$
CREATE PROCEDURE sp_reconciliation_discrepancies()
BEGIN
    -- Check 1: each transaction's journal debits must equal credits.
    SELECT
        'UNBALANCED_JOURNAL' AS discrepancy_type,
        t.transaction_id,
        CAST(NULL AS SIGNED) AS wallet_id,
        SUM(jl.debit_minor) AS debit_minor,
        SUM(jl.credit_minor) AS credit_minor,
        SUM(jl.debit_minor) - SUM(jl.credit_minor) AS difference_minor
    FROM transactions AS t
    INNER JOIN journal_lines AS jl
        ON jl.transaction_id = t.transaction_id
    GROUP BY t.transaction_id
    HAVING SUM(jl.debit_minor) <> SUM(jl.credit_minor)

    UNION ALL

    -- Check 2: wallet ledger balance must equal its wallet-liability
    -- journal balance (credits minus debits).
    SELECT
        'WALLET_LEDGER_VS_JOURNAL' AS discrepancy_type,
        NULL AS transaction_id,
        w.wallet_id,
        COALESCE(ledger_totals.ledger_minor, 0) AS debit_minor,
        COALESCE(journal_totals.journal_minor, 0) AS credit_minor,
        COALESCE(ledger_totals.ledger_minor, 0)
          - COALESCE(journal_totals.journal_minor, 0) AS difference_minor
    FROM wallets AS w
    LEFT JOIN (
        SELECT wallet_id, SUM(amount_minor) AS ledger_minor
        FROM ledger_entries
        GROUP BY wallet_id
    ) AS ledger_totals
        ON ledger_totals.wallet_id = w.wallet_id
    LEFT JOIN (
        SELECT account_id, SUM(credit_minor - debit_minor) AS journal_minor
        FROM journal_lines
        WHERE account_code = 'WALLET_LIABILITY'
        GROUP BY account_id
    ) AS journal_totals
        ON journal_totals.account_id = w.wallet_id
    WHERE COALESCE(ledger_totals.ledger_minor, 0)
       <> COALESCE(journal_totals.journal_minor, 0);
END$$


DROP PROCEDURE IF EXISTS sp_run_reconciliation$$
CREATE PROCEDURE sp_run_reconciliation()
BEGIN
    DECLARE v_discrepancy_count INT DEFAULT 0;
    DECLARE v_status VARCHAR(32);
    DECLARE v_details TEXT;

    DROP TEMPORARY TABLE IF EXISTS tmp_reconciliation_discrepancies;

    CREATE TEMPORARY TABLE tmp_reconciliation_discrepancies AS
    SELECT
        'UNBALANCED_JOURNAL' AS discrepancy_type,
        t.transaction_id,
        CAST(NULL AS SIGNED) AS wallet_id,
        SUM(jl.debit_minor) AS debit_minor,
        SUM(jl.credit_minor) AS credit_minor,
        SUM(jl.debit_minor) - SUM(jl.credit_minor) AS difference_minor
    FROM transactions AS t
    INNER JOIN journal_lines AS jl
        ON jl.transaction_id = t.transaction_id
    GROUP BY t.transaction_id
    HAVING SUM(jl.debit_minor) <> SUM(jl.credit_minor)

    UNION ALL

    SELECT
        'WALLET_LEDGER_VS_JOURNAL',
        NULL,
        w.wallet_id,
        COALESCE(ledger_totals.ledger_minor, 0),
        COALESCE(journal_totals.journal_minor, 0),
        COALESCE(ledger_totals.ledger_minor, 0)
          - COALESCE(journal_totals.journal_minor, 0)
    FROM wallets AS w
    LEFT JOIN (
        SELECT wallet_id, SUM(amount_minor) AS ledger_minor
        FROM ledger_entries
        GROUP BY wallet_id
    ) AS ledger_totals
        ON ledger_totals.wallet_id = w.wallet_id
    LEFT JOIN (
        SELECT account_id, SUM(credit_minor - debit_minor) AS journal_minor
        FROM journal_lines
        WHERE account_code = 'WALLET_LIABILITY'
        GROUP BY account_id
    ) AS journal_totals
        ON journal_totals.account_id = w.wallet_id
    WHERE COALESCE(ledger_totals.ledger_minor, 0)
       <> COALESCE(journal_totals.journal_minor, 0);

    SELECT COUNT(*)
      INTO v_discrepancy_count
      FROM tmp_reconciliation_discrepancies;

    IF v_discrepancy_count = 0 THEN
        SET v_status = 'success';
        SET v_details = 'No discrepancies found in journal balancing or wallet ledger-to-liability comparison.';
    ELSE
        SET v_status = 'failed';
        SELECT GROUP_CONCAT(
                   CONCAT(
                       discrepancy_type,
                       ': transaction_id=', COALESCE(transaction_id, 'NULL'),
                       ', wallet_id=', COALESCE(wallet_id, 'NULL'),
                       ', difference_minor=', difference_minor
                   )
                   SEPARATOR '; '
               )
          INTO v_details
          FROM tmp_reconciliation_discrepancies;
    END IF;

    INSERT INTO reconciliation_runs(status, discrepancies)
    VALUES (v_status, COALESCE(v_details, 'No discrepancy details available.'));

    SELECT
        LAST_INSERT_ID() AS run_id,
        v_status AS reconciliation_status,
        v_discrepancy_count AS discrepancy_count,
        v_details AS details;

    SELECT *
    FROM tmp_reconciliation_discrepancies
    ORDER BY discrepancy_type, transaction_id, wallet_id;

    DROP TEMPORARY TABLE IF EXISTS tmp_reconciliation_discrepancies;
END$$


DROP PROCEDURE IF EXISTS sp_reconciliation_run_history$$
CREATE PROCEDURE sp_reconciliation_run_history(
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT
        run_id,
        status,
        discrepancies,
        created_at
    FROM reconciliation_runs
    WHERE (p_start_date IS NULL OR created_at >= p_start_date)
      AND (p_end_date IS NULL OR created_at < DATE_ADD(p_end_date, INTERVAL 1 DAY))
    ORDER BY created_at DESC, run_id DESC;
END$$


-- -------------------------------------------------------------
-- PROCEDURES: AUDIT, EVENTS, NOTIFICATIONS, POLICIES
-- -------------------------------------------------------------

DROP PROCEDURE IF EXISTS sp_get_audit_logs$$
CREATE PROCEDURE sp_get_audit_logs(
    IN p_actor_user_id INT,
    IN p_entity_type VARCHAR(64),
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT
        a.audit_id,
        a.actor_user_id,
        u.name AS actor_name,
        a.action,
        a.entity_type,
        a.entity_id,
        a.old_value,
        a.new_value,
        a.reason,
        a.correlation_id,
        a.created_at
    FROM audit_logs AS a
    LEFT JOIN users AS u ON u.user_id = a.actor_user_id
    WHERE (p_actor_user_id IS NULL OR a.actor_user_id = p_actor_user_id)
      AND (p_entity_type IS NULL OR a.entity_type = p_entity_type)
      AND (p_start_date IS NULL OR a.created_at >= p_start_date)
      AND (p_end_date IS NULL OR a.created_at < DATE_ADD(p_end_date, INTERVAL 1 DAY))
    ORDER BY a.created_at DESC, a.audit_id DESC;
END$$


DROP PROCEDURE IF EXISTS sp_get_transaction_state_history$$
CREATE PROCEDURE sp_get_transaction_state_history(IN p_transaction_id INT)
BEGIN
    SELECT
        e.event_id,
        e.transaction_id,
        e.old_state,
        e.new_state,
        e.actor_user_id,
        u.name AS actor_name,
        e.reason,
        e.created_at
    FROM transaction_state_events AS e
    LEFT JOIN users AS u ON u.user_id = e.actor_user_id
    WHERE e.transaction_id = p_transaction_id
    ORDER BY e.created_at, e.event_id;
END$$


DROP PROCEDURE IF EXISTS sp_get_intent_state_history$$
CREATE PROCEDURE sp_get_intent_state_history(IN p_intent_id INT)
BEGIN
    SELECT
        e.event_id,
        e.intent_id,
        e.old_state,
        e.new_state,
        e.actor_user_id,
        u.name AS actor_name,
        e.reason,
        e.created_at
    FROM transaction_intent_events AS e
    LEFT JOIN users AS u ON u.user_id = e.actor_user_id
    WHERE e.intent_id = p_intent_id
    ORDER BY e.created_at, e.event_id;
END$$


DROP PROCEDURE IF EXISTS sp_get_customer_notifications$$
CREATE PROCEDURE sp_get_customer_notifications(
    IN p_user_id INT,
    IN p_is_read TINYINT
)
BEGIN
    SELECT
        notification_id,
        user_id,
        notification_type,
        title,
        message,
        transaction_id,
        is_read,
        created_at
    FROM notifications
    WHERE user_id = p_user_id
      AND (p_is_read IS NULL OR is_read = p_is_read)
    ORDER BY created_at DESC, notification_id DESC;
END$$


DROP PROCEDURE IF EXISTS sp_list_transaction_policies$$
CREATE PROCEDURE sp_list_transaction_policies()
BEGIN
    SELECT
        policy_key,
        policy_value AS value_minor_or_basis_points,
        updated_at
    FROM transaction_policies
    ORDER BY policy_key;
END$$


DROP PROCEDURE IF EXISTS sp_customer_activity_summary$$
CREATE PROCEDURE sp_customer_activity_summary(
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT
        u.user_id,
        u.name,
        COUNT(DISTINCT le.transaction_id) AS transaction_count,
        SUM(CASE WHEN le.amount_minor > 0 THEN le.amount_minor ELSE 0 END) AS credits_minor,
        SUM(CASE WHEN le.amount_minor < 0 THEN ABS(le.amount_minor) ELSE 0 END) AS debits_minor,
        fn_format_egp(SUM(CASE WHEN le.amount_minor > 0 THEN le.amount_minor ELSE 0 END)) AS credits_egp,
        fn_format_egp(SUM(CASE WHEN le.amount_minor < 0 THEN ABS(le.amount_minor) ELSE 0 END)) AS debits_egp
    FROM users AS u
    INNER JOIN wallets AS w ON w.user_id = u.user_id
    LEFT JOIN ledger_entries AS le
        ON le.wallet_id = w.wallet_id
       AND (p_start_date IS NULL OR le.created_at >= p_start_date)
       AND (p_end_date IS NULL OR le.created_at < DATE_ADD(p_end_date, INTERVAL 1 DAY))
    WHERE u.role = 'customer'
    GROUP BY u.user_id, u.name
    ORDER BY transaction_count DESC, u.name;
END$$

DELIMITER ;

-- =============================================================
-- EXAMPLE CALLS
-- Uncomment and run individually when needed.
-- =============================================================

-- CALL sp_list_wallets();
-- CALL sp_get_wallet_details(1);
-- CALL sp_customer_directory(NULL);              -- all customers
-- CALL sp_customer_directory('active');          -- active customers only
-- CALL sp_customer_account_report(2);
-- CALL sp_get_transaction_history(1, NULL, NULL, NULL);
-- CALL sp_get_transaction_history(1, '2026-11-01', '2026-11-30', 'transfer');
-- CALL sp_get_wallet_statement(1, NULL, NULL);
-- CALL sp_get_wallet_statement(1, '2026-11-01', '2026-11-30');
-- CALL sp_transaction_details(6);
-- CALL sp_transaction_summary_by_period('2026-11-01', '2026-11-30');
-- CALL sp_top_wallet_balances(5);
-- CALL sp_get_journal_for_transaction(6);
-- CALL sp_reconciliation_discrepancies();
-- CALL sp_run_reconciliation();
-- CALL sp_reconciliation_run_history(NULL, NULL);
-- CALL sp_get_audit_logs(NULL, NULL, NULL, NULL);
-- CALL sp_get_transaction_state_history(5);
-- CALL sp_get_intent_state_history(1);
-- CALL sp_get_customer_notifications(2, NULL);
-- CALL sp_get_customer_notifications(2, 0);     -- unread only
-- CALL sp_list_transaction_policies();
-- CALL sp_customer_activity_summary('2026-11-01', '2026-11-30');

-- Function examples:
-- SELECT fn_wallet_balance(1) AS balance_minor;
-- SELECT fn_format_egp(fn_wallet_balance(1)) AS balance_egp;
-- SELECT fn_customer_wallet_id(2) AS wallet_id;
-- SELECT fn_transfer_fee_minor(10000) AS fee_minor;
-- SELECT fn_wallet_transaction_count(1) AS transaction_count;
