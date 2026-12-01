-- =============================================================
-- E-WALLET DEMO DATA
-- Target schema: INITIAL-DESGIN.sql
--
-- IMPORTANT:
-- 1) Run INITIAL-DESGIN.sql first, then run this file.
-- 2) This is a one-time demo seed for a fresh database.
--    The schema makes transactions, ledger entries, journal lines,
--    audit logs and state-event rows immutable, so do not rerun it
--    against an already-populated database.
-- 3) All amounts are integer piastres (minor EGP units):
--    10000 = EGP 100.00.
-- 4) Password values are deliberately non-authentic demo placeholders.
--    Replace them with real application-generated password hashes
--    before using any account in an application.
-- =============================================================

USE E_Wallet;

-- -------------------------------------------------------------
-- 1. USERS
-- One admin plus nine customers.
-- -------------------------------------------------------------
INSERT INTO users
(user_id, name, email, phone, password_hash, role, status, created_at)
VALUES
(1,  'System Admin', 'admin@ewallet.test',  '+201000000001', 'DEMO_HASH_NOT_FOR_AUTH', 'admin',    'active',   '2026-10-01 09:00:00'),
(2,  'Ahmed Hassan', 'ahmed.hassan@test.com', '+201000000002', 'DEMO_HASH_NOT_FOR_AUTH', 'customer', 'active',   '2026-10-02 10:00:00'),
(3,  'Sara Ali',     'sara.ali@test.com',     '+201000000003', 'DEMO_HASH_NOT_FOR_AUTH', 'customer', 'active',   '2026-10-03 11:15:00'),
(4,  'Omar Khaled',  'omar.khaled@test.com',  '+201000000004', 'DEMO_HASH_NOT_FOR_AUTH', 'customer', 'active',   '2026-10-04 12:30:00'),
(5,  'Mona Ibrahim', 'mona.ibrahim@test.com', '+201000000005', 'DEMO_HASH_NOT_FOR_AUTH', 'customer', 'active',   '2026-10-05 13:45:00'),
(6,  'Youssef Adel', 'youssef.adel@test.com', '+201000000006', 'DEMO_HASH_NOT_FOR_AUTH', 'customer', 'active',   '2026-10-06 08:20:00'),
(7,  'Nour Samir',   'nour.samir@test.com',   '+201000000007', 'DEMO_HASH_NOT_FOR_AUTH', 'customer', 'active',   '2026-10-07 14:10:00'),
(8,  'Karim Fathy',  'karim.fathy@test.com',  '+201000000008', 'DEMO_HASH_NOT_FOR_AUTH', 'customer', 'inactive', '2026-10-08 15:25:00'),
(9,  'Laila Mostafa','laila.mostafa@test.com','+201000000009', 'DEMO_HASH_NOT_FOR_AUTH', 'customer', 'active',   '2026-10-09 16:40:00'),
(10, 'Hana Tarek',   'hana.tarek@test.com',   '+201000000010', 'DEMO_HASH_NOT_FOR_AUTH', 'customer', 'active',   '2026-10-10 17:55:00');

-- -------------------------------------------------------------
-- 2. WALLETS
-- The schema enforces one wallet per user and EGP only.
-- -------------------------------------------------------------
INSERT INTO wallets (wallet_id, user_id, currency, created_at)
VALUES
(1, 2, 'EGP', '2026-10-02 10:05:00'),
(2, 3, 'EGP', '2026-10-03 11:20:00'),
(3, 4, 'EGP', '2026-10-04 12:35:00'),
(4, 5, 'EGP', '2026-10-05 13:50:00'),
(5, 6, 'EGP', '2026-10-06 08:25:00'),
(6, 7, 'EGP', '2026-10-07 14:15:00'),
(7, 8, 'EGP', '2026-10-08 15:30:00'),
(8, 9, 'EGP', '2026-10-09 16:45:00'),
(9, 10,'EGP', '2026-10-10 18:00:00');

-- -------------------------------------------------------------
-- 3. COMPLETED TRANSACTIONS
-- A transfer is represented by one transaction and two ledger
-- entries: negative for sender, positive for receiver.
-- Transaction 19 reverses transaction 5 (a withdrawal).
-- -------------------------------------------------------------
INSERT INTO transactions
(transaction_id, idempotency_key, request_hash, transaction_type,
 amount_minor, status, description, reversal_of_transaction_id, created_at)
VALUES
(1,  'seed-dep-001', 'hash-seed-001', 'deposit',    500000, 'completed', 'Initial cash deposit - Ahmed', NULL, '2026-11-01 09:00:00'),
(2,  'seed-dep-002', 'hash-seed-002', 'deposit',    300000, 'completed', 'Initial cash deposit - Sara', NULL, '2026-11-01 09:15:00'),
(3,  'seed-dep-003', 'hash-seed-003', 'deposit',    250000, 'completed', 'Initial cash deposit - Omar', NULL, '2026-11-02 10:00:00'),
(4,  'seed-dep-004', 'hash-seed-004', 'deposit',    400000, 'completed', 'Initial cash deposit - Mona', NULL, '2026-11-02 10:30:00'),
(5,  'seed-wd-001',  'hash-seed-005', 'withdrawal',  50000, 'completed', 'ATM withdrawal - Ahmed', NULL, '2026-11-03 11:00:00'),
(6,  'seed-tr-001',  'hash-seed-006', 'transfer',    75000, 'completed', 'Ahmed sent money to Sara', NULL, '2026-11-03 12:00:00'),
(7,  'seed-dep-005', 'hash-seed-007', 'deposit',    150000, 'completed', 'Cash deposit - Youssef', NULL, '2026-11-04 09:10:00'),
(8,  'seed-tr-002',  'hash-seed-008', 'transfer',    40000, 'completed', 'Sara sent money to Omar', NULL, '2026-11-04 10:20:00'),
(9,  'seed-wd-002',  'hash-seed-009', 'withdrawal',  30000, 'completed', 'Cash withdrawal - Mona', NULL, '2026-11-05 13:00:00'),
(10, 'seed-dep-006', 'hash-seed-010', 'deposit',    200000, 'completed', 'Cash deposit - Nour', NULL, '2026-11-06 08:30:00'),
(11, 'seed-tr-003',  'hash-seed-011', 'transfer',    25000, 'completed', 'Omar sent money to Mona', NULL, '2026-11-06 09:45:00'),
(12, 'seed-wd-003',  'hash-seed-012', 'withdrawal',  20000, 'completed', 'Cash withdrawal - Youssef', NULL, '2026-11-07 14:00:00'),
(13, 'seed-dep-007', 'hash-seed-013', 'deposit',    100000, 'completed', 'Cash deposit - Laila', NULL, '2026-11-08 10:00:00'),
(14, 'seed-tr-004',  'hash-seed-014', 'transfer',    60000, 'completed', 'Ahmed sent money to Nour', NULL, '2026-11-09 11:30:00'),
(15, 'seed-wd-004',  'hash-seed-015', 'withdrawal',  15000, 'completed', 'Cash withdrawal - Sara', NULL, '2026-11-10 12:00:00'),
(16, 'seed-dep-008', 'hash-seed-016', 'deposit',    125000, 'completed', 'Cash deposit - Hana', NULL, '2026-11-11 09:00:00'),
(17, 'seed-tr-005',  'hash-seed-017', 'transfer',    35000, 'completed', 'Mona sent money to Hana', NULL, '2026-11-12 15:15:00'),
(18, 'seed-wd-005',  'hash-seed-018', 'withdrawal',  10000, 'completed', 'Cash withdrawal - Nour', NULL, '2026-11-13 16:00:00'),
(19, 'seed-rev-001', 'hash-seed-019', 'reversal',    50000, 'completed', 'Reversal of Ahmed ATM withdrawal', 5, '2026-11-14 09:00:00'),
(20, 'seed-tr-006',  'hash-seed-020', 'transfer',    18000, 'completed', 'Laila sent money to Ahmed', NULL, '2026-11-15 10:00:00'),
(21, 'seed-dep-009', 'hash-seed-021', 'deposit',     80000, 'completed', 'Cash deposit - Karim', NULL, '2026-11-16 11:00:00'),
(22, 'seed-wd-006',  'hash-seed-022', 'withdrawal',  12000, 'completed', 'Cash withdrawal - Hana', NULL, '2026-11-17 12:00:00');

-- -------------------------------------------------------------
-- 4. LEDGER ENTRIES
-- Positive = wallet credited; negative = wallet debited.
-- Every transaction's ledger entries net to zero only for
-- transfers; deposits/withdrawals/reversals affect one wallet.
-- -------------------------------------------------------------
INSERT INTO ledger_entries (entry_id, transaction_id, wallet_id, amount_minor, created_at)
VALUES
(1, 1, 1,  500000, '2026-11-01 09:00:00'),
(2, 2, 2,  300000, '2026-11-01 09:15:00'),
(3, 3, 3,  250000, '2026-11-02 10:00:00'),
(4, 4, 4,  400000, '2026-11-02 10:30:00'),
(5, 5, 1,  -50000, '2026-11-03 11:00:00'),
(6, 6, 1,  -75000, '2026-11-03 12:00:00'),
(7, 6, 2,   75000, '2026-11-03 12:00:00'),
(8, 7, 5,  150000, '2026-11-04 09:10:00'),
(9, 8, 2,  -40000, '2026-11-04 10:20:00'),
(10,8, 3,   40000, '2026-11-04 10:20:00'),
(11,9, 4,  -30000, '2026-11-05 13:00:00'),
(12,10,6,  200000, '2026-11-06 08:30:00'),
(13,11,3,  -25000, '2026-11-06 09:45:00'),
(14,11,4,   25000, '2026-11-06 09:45:00'),
(15,12,5,  -20000, '2026-11-07 14:00:00'),
(16,13,8,  100000, '2026-11-08 10:00:00'),
(17,14,1,  -60000, '2026-11-09 11:30:00'),
(18,14,6,   60000, '2026-11-09 11:30:00'),
(19,15,2,  -15000, '2026-11-10 12:00:00'),
(20,16,9,  125000, '2026-11-11 09:00:00'),
(21,17,4,  -35000, '2026-11-12 15:15:00'),
(22,17,9,   35000, '2026-11-12 15:15:00'),
(23,18,6,  -10000, '2026-11-13 16:00:00'),
(24,19,1,   50000, '2026-11-14 09:00:00'),
(25,20,8,  -18000, '2026-11-15 10:00:00'),
(26,20,1,   18000, '2026-11-15 10:00:00'),
(27,21,7,   80000, '2026-11-16 11:00:00'),
(28,22,9,  -12000, '2026-11-17 12:00:00');

-- -------------------------------------------------------------
-- 5. DOUBLE-ENTRY JOURNAL
-- Wallet liability is credited for deposits and debited for
-- withdrawals. Transfers debit sender liability and credit
-- receiver liability. The reversal restores the wallet liability.
-- Each transaction below has equal total debits and credits.
-- -------------------------------------------------------------
INSERT INTO journal_lines
(line_id, transaction_id, account_code, account_id, debit_minor, credit_minor, created_at)
VALUES
(1,1,'CASH_CLEARING',NULL,500000,0,'2026-11-01 09:00:00'),
(2,1,'WALLET_LIABILITY',1,0,500000,'2026-11-01 09:00:00'),
(3,2,'CASH_CLEARING',NULL,300000,0,'2026-11-01 09:15:00'),
(4,2,'WALLET_LIABILITY',2,0,300000,'2026-11-01 09:15:00'),
(5,3,'CASH_CLEARING',NULL,250000,0,'2026-11-02 10:00:00'),
(6,3,'WALLET_LIABILITY',3,0,250000,'2026-11-02 10:00:00'),
(7,4,'CASH_CLEARING',NULL,400000,0,'2026-11-02 10:30:00'),
(8,4,'WALLET_LIABILITY',4,0,400000,'2026-11-02 10:30:00'),
(9,5,'WALLET_LIABILITY',1,50000,0,'2026-11-03 11:00:00'),
(10,5,'CASH_CLEARING',NULL,0,50000,'2026-11-03 11:00:00'),
(11,6,'WALLET_LIABILITY',1,75000,0,'2026-11-03 12:00:00'),
(12,6,'WALLET_LIABILITY',2,0,75000,'2026-11-03 12:00:00'),
(13,7,'CASH_CLEARING',NULL,150000,0,'2026-11-04 09:10:00'),
(14,7,'WALLET_LIABILITY',5,0,150000,'2026-11-04 09:10:00'),
(15,8,'WALLET_LIABILITY',2,40000,0,'2026-11-04 10:20:00'),
(16,8,'WALLET_LIABILITY',3,0,40000,'2026-11-04 10:20:00'),
(17,9,'WALLET_LIABILITY',4,30000,0,'2026-11-05 13:00:00'),
(18,9,'CASH_CLEARING',NULL,0,30000,'2026-11-05 13:00:00'),
(19,10,'CASH_CLEARING',NULL,200000,0,'2026-11-06 08:30:00'),
(20,10,'WALLET_LIABILITY',6,0,200000,'2026-11-06 08:30:00'),
(21,11,'WALLET_LIABILITY',3,25000,0,'2026-11-06 09:45:00'),
(22,11,'WALLET_LIABILITY',4,0,25000,'2026-11-06 09:45:00'),
(23,12,'WALLET_LIABILITY',5,20000,0,'2026-11-07 14:00:00'),
(24,12,'CASH_CLEARING',NULL,0,20000,'2026-11-07 14:00:00'),
(25,13,'CASH_CLEARING',NULL,100000,0,'2026-11-08 10:00:00'),
(26,13,'WALLET_LIABILITY',8,0,100000,'2026-11-08 10:00:00'),
(27,14,'WALLET_LIABILITY',1,60000,0,'2026-11-09 11:30:00'),
(28,14,'WALLET_LIABILITY',6,0,60000,'2026-11-09 11:30:00'),
(29,15,'WALLET_LIABILITY',2,15000,0,'2026-11-10 12:00:00'),
(30,15,'CASH_CLEARING',NULL,0,15000,'2026-11-10 12:00:00'),
(31,16,'CASH_CLEARING',NULL,125000,0,'2026-11-11 09:00:00'),
(32,16,'WALLET_LIABILITY',9,0,125000,'2026-11-11 09:00:00'),
(33,17,'WALLET_LIABILITY',4,35000,0,'2026-11-12 15:15:00'),
(34,17,'WALLET_LIABILITY',9,0,35000,'2026-11-12 15:15:00'),
(35,18,'WALLET_LIABILITY',6,10000,0,'2026-11-13 16:00:00'),
(36,18,'CASH_CLEARING',NULL,0,10000,'2026-11-13 16:00:00'),
(37,19,'CASH_CLEARING',NULL,50000,0,'2026-11-14 09:00:00'),
(38,19,'WALLET_LIABILITY',1,0,50000,'2026-11-14 09:00:00'),
(39,20,'WALLET_LIABILITY',8,18000,0,'2026-11-15 10:00:00'),
(40,20,'WALLET_LIABILITY',1,0,18000,'2026-11-15 10:00:00'),
(41,21,'CASH_CLEARING',NULL,80000,0,'2026-11-16 11:00:00'),
(42,21,'WALLET_LIABILITY',7,0,80000,'2026-11-16 11:00:00'),
(43,22,'WALLET_LIABILITY',9,12000,0,'2026-11-17 12:00:00'),
(44,22,'CASH_CLEARING',NULL,0,12000,'2026-11-17 12:00:00');

-- -------------------------------------------------------------
-- 6. WORKFLOW ROWS
-- Original transaction 5 is marked reversed because transaction
-- 19 reverses it. All other completed transactions remain completed.
-- -------------------------------------------------------------
INSERT INTO transaction_workflows (transaction_id, state, updated_at)
VALUES
(1,'completed','2026-11-01 09:00:00'), (2,'completed','2026-11-01 09:15:00'),
(3,'completed','2026-11-02 10:00:00'), (4,'completed','2026-11-02 10:30:00'),
(5,'reversed','2026-11-14 09:00:00'),  (6,'completed','2026-11-03 12:00:00'),
(7,'completed','2026-11-04 09:10:00'), (8,'completed','2026-11-04 10:20:00'),
(9,'completed','2026-11-05 13:00:00'), (10,'completed','2026-11-06 08:30:00'),
(11,'completed','2026-11-06 09:45:00'),(12,'completed','2026-11-07 14:00:00'),
(13,'completed','2026-11-08 10:00:00'),(14,'completed','2026-11-09 11:30:00'),
(15,'completed','2026-11-10 12:00:00'),(16,'completed','2026-11-11 09:00:00'),
(17,'completed','2026-11-12 15:15:00'),(18,'completed','2026-11-13 16:00:00'),
(19,'completed','2026-11-14 09:00:00'),(20,'completed','2026-11-15 10:00:00'),
(21,'completed','2026-11-16 11:00:00'),(22,'completed','2026-11-17 12:00:00');

-- -------------------------------------------------------------
-- 7. TRANSACTION INTENTS AND THEIR STATE EVENTS
-- These are illustrative intent lifecycle records. Intent payload
-- fields are immutable; only state is intended to transition.
-- -------------------------------------------------------------
INSERT INTO transaction_intents
(intent_id, idempotency_key, user_id, wallet_id, counterparty_wallet_id,
 operation, amount_minor, state, created_at, updated_at)
VALUES
(1,'intent-seed-001',2,1,NULL,'deposit',500000,'completed','2026-11-01 08:58:00','2026-11-01 09:00:00'),
(2,'intent-seed-002',2,1,2,'transfer',75000,'completed','2026-11-03 11:58:00','2026-11-03 12:00:00'),
(3,'intent-seed-003',5,4,NULL,'withdrawal',30000,'completed','2026-11-05 12:58:00','2026-11-05 13:00:00'),
(4,'intent-seed-004',9,8,1,'transfer',18000,'completed','2026-11-15 09:58:00','2026-11-15 10:00:00'),
(5,'intent-seed-005',10,9,NULL,'withdrawal',12000,'completed','2026-11-17 11:58:00','2026-11-17 12:00:00');

INSERT INTO transaction_intent_events
(event_id, intent_id, old_state, new_state, actor_user_id, reason, created_at)
VALUES
(1,1,NULL,'pending',2,'Customer initiated deposit','2026-11-01 08:58:00'),
(2,1,'pending','processing',1,'Deposit accepted for processing','2026-11-01 08:59:00'),
(3,1,'processing','completed',1,'Deposit completed','2026-11-01 09:00:00'),
(4,2,NULL,'pending',2,'Customer initiated transfer','2026-11-03 11:58:00'),
(5,2,'pending','processing',2,'Transfer passed initial validation','2026-11-03 11:59:00'),
(6,2,'processing','completed',1,'Transfer completed','2026-11-03 12:00:00'),
(7,3,NULL,'pending',5,'Customer initiated withdrawal','2026-11-05 12:58:00'),
(8,3,'pending','processing',1,'Withdrawal accepted','2026-11-05 12:59:00'),
(9,3,'processing','completed',1,'Withdrawal completed','2026-11-05 13:00:00'),
(10,4,NULL,'pending',9,'Customer initiated transfer','2026-11-15 09:58:00'),
(11,4,'pending','processing',9,'Transfer validated','2026-11-15 09:59:00'),
(12,4,'processing','completed',1,'Transfer completed','2026-11-15 10:00:00'),
(13,5,NULL,'pending',10,'Customer initiated withdrawal','2026-11-17 11:58:00'),
(14,5,'pending','processing',10,'Withdrawal validated','2026-11-17 11:59:00'),
(15,5,'processing','completed',1,'Withdrawal completed','2026-11-17 12:00:00');

-- -------------------------------------------------------------
-- 8. TRANSACTION STATE EVENTS
-- Record the completed lifecycle and the reversal of transaction 5.
-- -------------------------------------------------------------
INSERT INTO transaction_state_events
(event_id, transaction_id, old_state, new_state, actor_user_id, reason, created_at)
VALUES
(1,1,NULL,'completed',1,'Deposit posted','2026-11-01 09:00:00'),
(2,2,NULL,'completed',1,'Deposit posted','2026-11-01 09:15:00'),
(3,3,NULL,'completed',1,'Deposit posted','2026-11-02 10:00:00'),
(4,4,NULL,'completed',1,'Deposit posted','2026-11-02 10:30:00'),
(5,5,NULL,'completed',1,'Withdrawal posted','2026-11-03 11:00:00'),
(6,5,'completed','reversed',1,'Reversed by transaction 19','2026-11-14 09:00:00'),
(7,6,NULL,'completed',1,'Transfer posted','2026-11-03 12:00:00'),
(8,7,NULL,'completed',1,'Deposit posted','2026-11-04 09:10:00'),
(9,8,NULL,'completed',1,'Transfer posted','2026-11-04 10:20:00'),
(10,9,NULL,'completed',1,'Withdrawal posted','2026-11-05 13:00:00'),
(11,10,NULL,'completed',1,'Deposit posted','2026-11-06 08:30:00'),
(12,11,NULL,'completed',1,'Transfer posted','2026-11-06 09:45:00'),
(13,12,NULL,'completed',1,'Withdrawal posted','2026-11-07 14:00:00'),
(14,13,NULL,'completed',1,'Deposit posted','2026-11-08 10:00:00'),
(15,14,NULL,'completed',1,'Transfer posted','2026-11-09 11:30:00'),
(16,15,NULL,'completed',1,'Withdrawal posted','2026-11-10 12:00:00'),
(17,16,NULL,'completed',1,'Deposit posted','2026-11-11 09:00:00'),
(18,17,NULL,'completed',1,'Transfer posted','2026-11-12 15:15:00'),
(19,18,NULL,'completed',1,'Withdrawal posted','2026-11-13 16:00:00'),
(20,19,NULL,'completed',1,'Reversal posted','2026-11-14 09:00:00'),
(21,20,NULL,'completed',1,'Transfer posted','2026-11-15 10:00:00'),
(22,21,NULL,'completed',1,'Deposit posted','2026-11-16 11:00:00'),
(23,22,NULL,'completed',1,'Withdrawal posted','2026-11-17 12:00:00');

-- -------------------------------------------------------------
-- 9. POLICIES
-- Keep the schema's defaults; this INSERT is safe if values exist.
-- -------------------------------------------------------------
INSERT IGNORE INTO transaction_policies (policy_key, policy_value)
VALUES
('max_single_minor',100000000),
('daily_transfer_minor',200000000),
('daily_withdrawal_minor',50000000),
('transfer_fee_bps',0),
('transfer_fee_fixed_minor',0);

-- -------------------------------------------------------------
-- 10. AUDIT LOGS
-- Synthetic examples of administrative and customer actions.
-- -------------------------------------------------------------
INSERT INTO audit_logs
(audit_id, actor_user_id, action, entity_type, entity_id, old_value, new_value, reason, correlation_id, created_at)
VALUES
(1,1,'USER_REGISTERED','user','2',NULL,'active','Customer account created','seed-audit-001','2026-10-02 10:00:00'),
(2,1,'USER_REGISTERED','user','3',NULL,'active','Customer account created','seed-audit-002','2026-10-03 11:15:00'),
(3,1,'USER_DEACTIVATED','user','8','active','inactive','Demo inactive customer','seed-audit-003','2026-10-08 15:30:00'),
(4,2,'DEPOSIT_CREATED','transaction','1',NULL,'500000','Initial wallet funding','seed-audit-004','2026-11-01 09:00:00'),
(5,2,'TRANSFER_CREATED','transaction','6',NULL,'75000','Transfer to Sara','seed-audit-005','2026-11-03 12:00:00'),
(6,1,'TRANSACTION_REVERSED','transaction','5','completed','reversed','Correction of withdrawal','seed-audit-006','2026-11-14 09:00:00'),
(7,1,'REVERSAL_CREATED','transaction','19',NULL,'50000','Reversal transaction posted','seed-audit-007','2026-11-14 09:00:00'),
(8,9,'TRANSFER_CREATED','transaction','20',NULL,'18000','Transfer to Ahmed','seed-audit-008','2026-11-15 10:00:00');

-- -------------------------------------------------------------
-- 11. NOTIFICATIONS
-- -------------------------------------------------------------
INSERT INTO notifications
(notification_id, user_id, notification_type, title, message, transaction_id, is_read, created_at)
VALUES
(1,2,'deposit','Deposit successful','Your wallet was credited with EGP 5,000.00.',1,1,'2026-11-01 09:01:00'),
(2,3,'deposit','Deposit successful','Your wallet was credited with EGP 3,000.00.',2,1,'2026-11-01 09:16:00'),
(3,2,'withdrawal','Withdrawal successful','EGP 500.00 was withdrawn from your wallet.',5,1,'2026-11-03 11:01:00'),
(4,2,'transfer','Transfer sent','You sent EGP 750.00 to Sara Ali.',6,1,'2026-11-03 12:01:00'),
(5,3,'transfer','Money received','You received EGP 750.00 from Ahmed Hassan.',6,0,'2026-11-03 12:01:00'),
(6,5,'withdrawal','Withdrawal successful','EGP 300.00 was withdrawn from your wallet.',9,0,'2026-11-05 13:01:00'),
(7,2,'reversal','Withdrawal reversed','EGP 500.00 was returned to your wallet.',19,0,'2026-11-14 09:01:00'),
(8,9,'transfer','Transfer sent','You sent EGP 180.00 to Ahmed Hassan.',20,0,'2026-11-15 10:01:00'),
(9,10,'withdrawal','Withdrawal successful','EGP 120.00 was withdrawn from your wallet.',22,0,'2026-11-17 12:01:00');

-- -------------------------------------------------------------
-- 12. RECONCILIATION RUNS
-- The sample run is marked successful; discrepancies is required.
-- -------------------------------------------------------------
INSERT INTO reconciliation_runs (run_id, status, discrepancies, created_at)
VALUES
(1,'success','No discrepancies found in the demo ledger and journal.','2026-11-18 02:00:00'),
(2,'success','All sampled transaction journal entries balance.','2026-11-19 02:00:00');

-- -------------------------------------------------------------
-- 13. QUICK VALIDATION CHECKS
-- Expected: 10 users, 9 wallets, 22 transactions.
-- -------------------------------------------------------------
SELECT 'users' AS table_name, COUNT(*) AS row_count FROM users
UNION ALL
SELECT 'wallets', COUNT(*) FROM wallets
UNION ALL
SELECT 'transactions', COUNT(*) FROM transactions
UNION ALL
SELECT 'ledger_entries', COUNT(*) FROM ledger_entries
UNION ALL
SELECT 'journal_lines', COUNT(*) FROM journal_lines;

-- Current wallet balances in EGP (balance = sum of append-only ledger).
SELECT
    w.wallet_id,
    u.name AS customer_name,
    w.currency,
    ROUND(COALESCE(SUM(le.amount_minor), 0) / 100, 2) AS balance_egp
FROM wallets AS w
JOIN users AS u ON u.user_id = w.user_id
LEFT JOIN ledger_entries AS le ON le.wallet_id = w.wallet_id
GROUP BY w.wallet_id, u.name, w.currency
ORDER BY balance_egp DESC;
