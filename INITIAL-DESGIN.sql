-- Creating DB
CREATE DATABASE IF NOT EXISTS E_Wallet
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_general_ci;

USE E_Wallet;


-- USERS
CREATE TABLE IF NOT EXISTS users (
    user_id       INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(255) NOT NULL,
    email         VARCHAR(255) NOT NULL COLLATE utf8mb4_general_ci UNIQUE,
    phone         VARCHAR(32)  NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role          VARCHAR(16)  NOT NULL,
    status        VARCHAR(16)  NOT NULL DEFAULT 'active',
    created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_users_role   CHECK (role   IN ('customer','admin')),
    CONSTRAINT chk_users_status CHECK (status IN ('active','inactive'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- WALLETS
CREATE TABLE IF NOT EXISTS wallets (
    wallet_id  INT AUTO_INCREMENT PRIMARY KEY,
    user_id    INT NOT NULL UNIQUE,
    currency   VARCHAR(8) NOT NULL DEFAULT 'EGP',
    created_at TIMESTAMP  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_wallets_user FOREIGN KEY (user_id) REFERENCES users(user_id),
    CONSTRAINT chk_wallets_currency CHECK (currency = 'EGP')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- TRANSACTIONS
CREATE TABLE IF NOT EXISTS transactions (
    transaction_id            INT AUTO_INCREMENT PRIMARY KEY,
    idempotency_key           VARCHAR(255) NOT NULL UNIQUE,
    request_hash              VARCHAR(255) NOT NULL,
    transaction_type          VARCHAR(16)  NOT NULL,
    amount_minor              BIGINT       NOT NULL,
    status                    VARCHAR(16)  NOT NULL,
    description               TEXT,
    reversal_of_transaction_id INT NULL,
    created_at                TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_tx_type   CHECK (transaction_type IN ('deposit','withdrawal','transfer','reversal')),
    CONSTRAINT chk_tx_amount CHECK (amount_minor > 0),
    CONSTRAINT chk_tx_status CHECK (status = 'completed'),
    CONSTRAINT fk_tx_reversal FOREIGN KEY (reversal_of_transaction_id) REFERENCES transactions(transaction_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- LEDGER ENTRIES
CREATE TABLE IF NOT EXISTS ledger_entries (
    entry_id       INT AUTO_INCREMENT PRIMARY KEY,
    transaction_id INT    NOT NULL,
    wallet_id      INT    NOT NULL,
    amount_minor   BIGINT NOT NULL,
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_ledger_tx     FOREIGN KEY (transaction_id) REFERENCES transactions(transaction_id),
    CONSTRAINT fk_ledger_wallet FOREIGN KEY (wallet_id)      REFERENCES wallets(wallet_id),
    CONSTRAINT chk_ledger_amount CHECK (amount_minor <> 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE INDEX idx_ledger_wallet      ON ledger_entries(wallet_id);
CREATE INDEX idx_ledger_transaction ON ledger_entries(transaction_id);


-- JOURNAL LINES
CREATE TABLE IF NOT EXISTS journal_lines (
    line_id        INT AUTO_INCREMENT PRIMARY KEY,
    transaction_id INT    NOT NULL,
    account_code   VARCHAR(64) NOT NULL,
    account_id     INT NULL,
    debit_minor    BIGINT NOT NULL DEFAULT 0,
    credit_minor   BIGINT NOT NULL DEFAULT 0,
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_journal_tx FOREIGN KEY (transaction_id) REFERENCES transactions(transaction_id),
    CONSTRAINT chk_journal_debit  CHECK (debit_minor  >= 0),
    CONSTRAINT chk_journal_credit CHECK (credit_minor >= 0),
    CONSTRAINT chk_journal_one_side CHECK (
        (debit_minor = 0 AND credit_minor > 0) OR
        (credit_minor = 0 AND debit_minor > 0)
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE INDEX idx_journal_transaction ON journal_lines(transaction_id);
CREATE UNIQUE INDEX idx_one_reversal_per_transaction ON transactions(reversal_of_transaction_id);


-- WORKFLOWS
CREATE TABLE IF NOT EXISTS transaction_workflows (
    transaction_id INT PRIMARY KEY,
    state          VARCHAR(16) NOT NULL,
    updated_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
                                ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_workflow_tx FOREIGN KEY (transaction_id) REFERENCES transactions(transaction_id),
    CONSTRAINT chk_workflow_state CHECK (state IN ('pending','processing','completed','failed','cancelled','reversed'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- INTENTS
CREATE TABLE IF NOT EXISTS transaction_intents (
    intent_id                INT AUTO_INCREMENT PRIMARY KEY,
    idempotency_key          VARCHAR(255) NOT NULL UNIQUE,
    user_id                  INT NOT NULL,
    wallet_id                INT NOT NULL,
    counterparty_wallet_id   INT NULL,
    operation                VARCHAR(16) NOT NULL,
    amount_minor             BIGINT NOT NULL,
    state                    VARCHAR(16) NOT NULL,
    created_at               TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at               TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
                                       ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_intent_user FOREIGN KEY (user_id)   REFERENCES users(user_id),
    CONSTRAINT fk_intent_wallet FOREIGN KEY (wallet_id) REFERENCES wallets(wallet_id),
    CONSTRAINT fk_intent_counterparty FOREIGN KEY (counterparty_wallet_id) REFERENCES wallets(wallet_id),
    CONSTRAINT chk_intent_op    CHECK (operation IN ('deposit','withdrawal','transfer')),
    CONSTRAINT chk_intent_amt   CHECK (amount_minor > 0),
    CONSTRAINT chk_intent_state CHECK (state IN ('pending','processing','completed','failed','cancelled'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- INTENT EVENTS
CREATE TABLE IF NOT EXISTS transaction_intent_events (
    event_id       INT AUTO_INCREMENT PRIMARY KEY,
    intent_id      INT NOT NULL,
    old_state      VARCHAR(16) NULL,
    new_state      VARCHAR(16) NOT NULL,
    actor_user_id  INT NULL,
    reason         TEXT,
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_intent_event_intent FOREIGN KEY (intent_id) REFERENCES transaction_intents(intent_id),
    CONSTRAINT fk_intent_event_actor  FOREIGN KEY (actor_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- TRANSACTION STATE EVENTS
CREATE TABLE IF NOT EXISTS transaction_state_events (
    event_id       INT AUTO_INCREMENT PRIMARY KEY,
    transaction_id INT NOT NULL,
    old_state      VARCHAR(16) NULL,
    new_state      VARCHAR(16) NOT NULL,
    actor_user_id  INT NULL,
    reason         TEXT,
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_tx_event_tx    FOREIGN KEY (transaction_id) REFERENCES transactions(transaction_id),
    CONSTRAINT fk_tx_event_actor FOREIGN KEY (actor_user_id)  REFERENCES users(user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- POLICIES
CREATE TABLE IF NOT EXISTS transaction_policies (
    policy_key    VARCHAR(64) PRIMARY KEY,
    policy_value  BIGINT      NOT NULL,
    updated_at    TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
                              ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT chk_policy_value CHECK (policy_value >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
INSERT IGNORE INTO transaction_policies(policy_key, policy_value) VALUES
    ('max_single_minor',          100000000),
    ('daily_transfer_minor',      200000000),
    ('daily_withdrawal_minor',     50000000),
    ('transfer_fee_bps',                  0),
    ('transfer_fee_fixed_minor',          0);



-- AUDIT LOGS
CREATE TABLE IF NOT EXISTS audit_logs (
    audit_id       INT AUTO_INCREMENT PRIMARY KEY,
    actor_user_id  INT NULL,
    action         VARCHAR(128) NOT NULL,
    entity_type    VARCHAR(64)  NOT NULL,
    entity_id      VARCHAR(64),
    old_value      TEXT,
    new_value      TEXT,
    reason         TEXT,
    correlation_id VARCHAR(64),
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_audit_actor FOREIGN KEY (actor_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE INDEX idx_audit_created ON audit_logs(created_at);


-- NOTIFICATIONS
CREATE TABLE IF NOT EXISTS notifications (
    notification_id  INT AUTO_INCREMENT PRIMARY KEY,
    user_id          INT NOT NULL,
    notification_type VARCHAR(64) NOT NULL,
    title            VARCHAR(255) NOT NULL,
    message          TEXT NOT NULL,
    transaction_id   INT NULL,
    is_read          TINYINT NOT NULL DEFAULT 0,
    created_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users(user_id),
    CONSTRAINT fk_notif_tx   FOREIGN KEY (transaction_id) REFERENCES transactions(transaction_id),
    CONSTRAINT chk_notif_read CHECK (is_read IN (0,1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE INDEX idx_notifications_user ON notifications(user_id, is_read, created_at);


-- RECONCILIATION RUNS
CREATE TABLE IF NOT EXISTS reconciliation_runs (
    run_id        INT AUTO_INCREMENT PRIMARY KEY,
    status        VARCHAR(32) NOT NULL,
    discrepancies TEXT NOT NULL,
    created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- IMMMUTABLE TRIGGERS
DELIMITER //

CREATE TRIGGER ledger_no_update BEFORE UPDATE ON ledger_entries
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ledger entries are immutable';
END//

CREATE TRIGGER ledger_no_delete BEFORE DELETE ON ledger_entries
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ledger entries are immutable';
END//

CREATE TRIGGER transactions_no_update BEFORE UPDATE ON transactions
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transactions are immutable';
END//

CREATE TRIGGER transactions_no_delete BEFORE DELETE ON transactions
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transactions are immutable';
END//

CREATE TRIGGER journal_no_update BEFORE UPDATE ON journal_lines
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Journal lines are immutable';
END//

CREATE TRIGGER journal_no_delete BEFORE DELETE ON journal_lines
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Journal lines are immutable';
END//

CREATE TRIGGER audit_no_update BEFORE UPDATE ON audit_logs
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit logs are immutable';
END//

CREATE TRIGGER audit_no_delete BEFORE DELETE ON audit_logs
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit logs are immutable';
END//

CREATE TRIGGER tx_state_events_no_update BEFORE UPDATE ON transaction_state_events
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction state events are immutable';
END//

CREATE TRIGGER tx_state_events_no_delete BEFORE DELETE ON transaction_state_events
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction state events are immutable';
END//

CREATE TRIGGER intent_events_no_update BEFORE UPDATE ON transaction_intent_events
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Intent state events are immutable';
END//

CREATE TRIGGER intent_events_no_delete BEFORE DELETE ON transaction_intent_events
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Intent state events are immutable';
END//

CREATE TRIGGER intent_payload_no_update BEFORE UPDATE ON transaction_intents
FOR EACH ROW
BEGIN
    IF NOT (
        OLD.idempotency_key       <=> NEW.idempotency_key       AND
        OLD.user_id               <=> NEW.user_id               AND
        OLD.wallet_id             <=> NEW.wallet_id             AND
        OLD.counterparty_wallet_id <=> NEW.counterparty_wallet_id AND
        OLD.operation             <=> NEW.operation             AND
        OLD.amount_minor          <=> NEW.amount_minor
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction intent payload is immutable';
    END IF;
END//

-- Intent state transition guard
CREATE TRIGGER intent_state_transition_guard BEFORE UPDATE ON transaction_intents
FOR EACH ROW
BEGIN
    IF NOT (
        (OLD.state = 'pending'    AND NEW.state IN ('processing','failed','cancelled')) OR
        (OLD.state = 'processing' AND NEW.state IN ('completed','failed'))
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid transaction intent state transition';
    END IF;
END//

-- Workflow state transition guard
CREATE TRIGGER workflow_state_transition_guard BEFORE UPDATE ON transaction_workflows
FOR EACH ROW
BEGIN
    IF NOT (
        (OLD.state = 'pending'    AND NEW.state IN ('processing','failed','cancelled')) OR
        (OLD.state = 'processing' AND NEW.state IN ('completed','failed'))             OR
        (OLD.state = 'completed'  AND NEW.state = 'reversed')
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid transaction workflow state transition';
    END IF;
END//

DELIMITER ;

