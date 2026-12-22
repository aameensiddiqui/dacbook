-- Database-per-Service isolation enforced by MySQL grants, not just convention.
-- Each service connects only with its own dedicated user and cannot read other schemas.

CREATE DATABASE IF NOT EXISTS dacbook_core
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

CREATE DATABASE IF NOT EXISTS dacbook_admin
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

CREATE DATABASE IF NOT EXISTS dacbook_payments
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'core_user'@'%' IDENTIFIED BY 'core_dev_pass';
GRANT ALL PRIVILEGES ON dacbook_core.* TO 'core_user'@'%';

CREATE USER IF NOT EXISTS 'admin_user'@'%' IDENTIFIED BY 'admin_dev_pass';
GRANT ALL PRIVILEGES ON dacbook_admin.* TO 'admin_user'@'%';

CREATE USER IF NOT EXISTS 'pay_user'@'%' IDENTIFIED BY 'pay_dev_pass';
GRANT ALL PRIVILEGES ON dacbook_payments.* TO 'pay_user'@'%';

FLUSH PRIVILEGES;
