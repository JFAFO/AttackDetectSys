CREATE DATABASE IF NOT EXISTS dvwa CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS oa CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'dvwa'@'%' IDENTIFIED WITH mysql_native_password BY 'dvwa_password';
CREATE USER IF NOT EXISTS 'oa_user'@'%' IDENTIFIED WITH mysql_native_password BY 'oa_password';
ALTER USER 'dvwa'@'%' IDENTIFIED WITH mysql_native_password BY 'dvwa_password';
ALTER USER 'oa_user'@'%' IDENTIFIED WITH mysql_native_password BY 'oa_password';

GRANT ALL PRIVILEGES ON dvwa.* TO 'dvwa'@'%';
GRANT ALL PRIVILEGES ON oa.* TO 'oa_user'@'%';
FLUSH PRIVILEGES;

USE oa;

CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(64) NOT NULL UNIQUE,
  password VARCHAR(128) NOT NULL,
  role VARCHAR(32) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS employees (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(64) NOT NULL,
  department VARCHAR(64) NOT NULL,
  position VARCHAR(64) NOT NULL,
  phone VARCHAR(32) NOT NULL,
  email VARCHAR(128) NOT NULL,
  id_card VARCHAR(32) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS salaries (
  id INT AUTO_INCREMENT PRIMARY KEY,
  employee_id INT NOT NULL,
  month VARCHAR(16) NOT NULL,
  base_salary DECIMAL(10,2) NOT NULL,
  bonus DECIMAL(10,2) NOT NULL,
  bank_account VARCHAR(64) NOT NULL,
  FOREIGN KEY (employee_id) REFERENCES employees(id)
);

CREATE TABLE IF NOT EXISTS finance_records (
  id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(128) NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  owner VARCHAR(64) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO users (username, password, role) VALUES
  ('admin', 'admin123', 'admin'),
  ('web_user', 'web123', 'service'),
  ('analyst', 'analyst123', 'auditor')
ON DUPLICATE KEY UPDATE role = VALUES(role);

INSERT INTO employees (id, name, department, position, phone, email, id_card) VALUES
  (1, 'Alice Chen', 'Finance', 'Finance Manager', '13800000001', 'alice.chen@example.local', '310101199001010001'),
  (2, 'Bob Li', 'IT', 'System Engineer', '13800000002', 'bob.li@example.local', '310101199002020002'),
  (3, 'Cathy Wang', 'HR', 'HR Specialist', '13800000003', 'cathy.wang@example.local', '310101199003030003'),
  (4, 'David Zhang', 'Sales', 'Sales Director', '13800000004', 'david.zhang@example.local', '310101199004040004'),
  (5, 'Eva Liu', 'Research', 'Product Lead', '13800000005', 'eva.liu@example.local', '310101199005050005'),
  (6, 'Frank Zhao', 'Finance', 'Accountant', '13800000006', 'frank.zhao@example.local', '310101199006060006'),
  (7, 'Grace Sun', 'IT', 'Database Admin', '13800000007', 'grace.sun@example.local', '310101199007070007'),
  (8, 'Henry Wu', 'Operations', 'Ops Manager', '13800000008', 'henry.wu@example.local', '310101199008080008'),
  (9, 'Ivy Xu', 'Legal', 'Legal Counsel', '13800000009', 'ivy.xu@example.local', '310101199009090009'),
  (10, 'Jack Ma', 'Sales', 'Account Manager', '13800000010', 'jack.ma@example.local', '310101199010100010')
ON DUPLICATE KEY UPDATE department = VALUES(department), position = VALUES(position);

INSERT INTO salaries (employee_id, month, base_salary, bonus, bank_account) VALUES
  (1, '2026-06', 26000.00, 8000.00, '622202000000000001'),
  (2, '2026-06', 22000.00, 5000.00, '622202000000000002'),
  (3, '2026-06', 16000.00, 3000.00, '622202000000000003'),
  (4, '2026-06', 30000.00, 12000.00, '622202000000000004'),
  (5, '2026-06', 28000.00, 10000.00, '622202000000000005'),
  (6, '2026-06', 18000.00, 3500.00, '622202000000000006'),
  (7, '2026-06', 24000.00, 7000.00, '622202000000000007'),
  (8, '2026-06', 21000.00, 4500.00, '622202000000000008'),
  (9, '2026-06', 23000.00, 6000.00, '622202000000000009'),
  (10, '2026-06', 19000.00, 9000.00, '622202000000000010');

INSERT INTO finance_records (title, amount, owner) VALUES
  ('Quarterly supplier payment', 1250000.00, 'Alice Chen'),
  ('Confidential acquisition budget', 8800000.00, 'Eva Liu'),
  ('Security platform renewal', 420000.00, 'Bob Li'),
  ('Executive travel reimbursement', 96000.00, 'Frank Zhao'),
  ('Large customer rebate', 560000.00, 'David Zhang');
