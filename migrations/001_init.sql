SET NAMES utf8mb4;
SET time_zone = '+00:00';

CREATE TABLE IF NOT EXISTS users (
    id            INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    email         VARCHAR(255)  NOT NULL,
    password_hash VARCHAR(255)  NOT NULL,
    created_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_users_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS categories (
    id         INT UNSIGNED              NOT NULL AUTO_INCREMENT,
    user_id    INT UNSIGNED              NOT NULL,
    name       VARCHAR(100)              NOT NULL,
    type       ENUM('income','expense')  NOT NULL,
    created_at DATETIME                  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_categories_user_type_name (user_id, type, name),
    CONSTRAINT fk_categories_user
        FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS recurring_expenses (
    id            INT UNSIGNED                                                       NOT NULL AUTO_INCREMENT,
    user_id       INT UNSIGNED                                                       NOT NULL,
    title         VARCHAR(150)                                                       NOT NULL,
    amount_cents  INT UNSIGNED                                                       NOT NULL,
    category_id   INT UNSIGNED                                                       NOT NULL,
    frequency     ENUM('monthly','4weeks','quarterly','halfyear','yearly')           NOT NULL,
    next_due_date DATE                                                               NOT NULL,
    active        TINYINT(1)                                                         NOT NULL DEFAULT 1,
    created_at    DATETIME                                                           NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_recurring_user_active (user_id, active),
    CONSTRAINT fk_recurring_user
        FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_recurring_category
        FOREIGN KEY (category_id) REFERENCES categories(id)
        ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS transactions (
    id            INT UNSIGNED              NOT NULL AUTO_INCREMENT,
    user_id       INT UNSIGNED              NOT NULL,
    type          ENUM('income','expense')  NOT NULL,
    date          DATE                      NOT NULL,
    title         VARCHAR(150)              NOT NULL,
    description   TEXT                      NULL,
    amount_cents  INT UNSIGNED              NOT NULL,
    category_id   INT UNSIGNED              NOT NULL,
    is_salary     TINYINT(1)                NOT NULL DEFAULT 0,
    recurring_id  INT UNSIGNED              NULL,
    created_at    DATETIME                  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME                  NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_transactions_user_date (user_id, date),
    KEY idx_transactions_user_type_date (user_id, type, date),
    CONSTRAINT fk_transactions_user
        FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_transactions_category
        FOREIGN KEY (category_id) REFERENCES categories(id)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_transactions_recurring
        FOREIGN KEY (recurring_id) REFERENCES recurring_expenses(id)
        ON DELETE SET NULL ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS login_attempts (
    id         INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    ip         VARCHAR(45)   NOT NULL,
    email      VARCHAR(255)  NULL,
    success    TINYINT(1)    NOT NULL DEFAULT 0,
    created_at DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_login_attempts_ip_created (ip, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
