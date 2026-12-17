DROP SCHEMA IF EXISTS shop CASCADE;
CREATE SCHEMA shop;
SET search_path = shop, public;

CREATE TABLE customers (
    customer_id  INTEGER PRIMARY KEY,
    name         TEXT NOT NULL,
    email        TEXT UNIQUE,
    city         TEXT,
    country      TEXT NOT NULL,
    signup_date  DATE NOT NULL,
    referred_by  INTEGER REFERENCES customers (customer_id)
);

CREATE TABLE categories (
    category_id  INTEGER PRIMARY KEY,
    name         TEXT NOT NULL,
    parent_id    INTEGER REFERENCES categories (category_id)
);

CREATE TABLE products (
    product_id   INTEGER PRIMARY KEY,
    name         TEXT NOT NULL,
    category_id  INTEGER NOT NULL REFERENCES categories (category_id),
    price        NUMERIC(10, 2) NOT NULL CHECK (price > 0),
    stock        INTEGER NOT NULL CHECK (stock >= 0),
    attributes   JSONB NOT NULL DEFAULT '{}'
);

CREATE TABLE orders (
    order_id     INTEGER PRIMARY KEY,
    customer_id  INTEGER NOT NULL REFERENCES customers (customer_id),
    ordered_at   TIMESTAMP NOT NULL,
    status       TEXT NOT NULL CHECK (status IN ('pending', 'shipped', 'delivered', 'cancelled'))
);

CREATE TABLE order_items (
    order_id     INTEGER NOT NULL REFERENCES orders (order_id),
    product_id   INTEGER NOT NULL REFERENCES products (product_id),
    quantity     INTEGER NOT NULL CHECK (quantity > 0),
    unit_price   NUMERIC(10, 2) NOT NULL,
    PRIMARY KEY (order_id, product_id)
);

CREATE TABLE payments (
    payment_id   INTEGER PRIMARY KEY,
    order_id     INTEGER NOT NULL REFERENCES orders (order_id),
    method       TEXT NOT NULL,
    amount       NUMERIC(10, 2) NOT NULL,
    paid_at      TIMESTAMP NOT NULL
);

CREATE TABLE departments (
    department_id  INTEGER PRIMARY KEY,
    name           TEXT NOT NULL
);

CREATE TABLE employees (
    employee_id    INTEGER PRIMARY KEY,
    name           TEXT NOT NULL,
    department_id  INTEGER REFERENCES departments (department_id),
    manager_id     INTEGER REFERENCES employees (employee_id),
    salary         NUMERIC(10, 2) NOT NULL,
    hired_on       DATE NOT NULL
);

INSERT INTO customers VALUES
    (1,  'Asha Patil',    'asha@example.com',   'Pune',      'India',   '2025-01-10', NULL),
    (2,  'Rahul Sharma',  'rahul@example.com',  'Mumbai',    'India',   '2025-01-22', 1),
    (3,  'Meera Nair',    'meera@example.com',  'Bengaluru', 'India',   '2025-02-03', 1),
    (4,  'John Smith',    'john@example.com',   'London',    'UK',      '2025-02-14', NULL),
    (5,  'Sara Weber',    'sara@example.com',   'Berlin',    'Germany', '2025-02-20', 4),
    (6,  'Vikram Joshi',  NULL,                 'Pune',      'India',   '2025-03-01', 2),
    (7,  'Emma Brown',    'emma@example.com',   'London',    'UK',      '2025-03-15', 4),
    (8,  'Lukas Meyer',   'lukas@example.com',  NULL,        'Germany', '2025-04-02', 5),
    (9,  'Priya Singh',   'priya@example.com',  'Mumbai',    'India',   '2025-04-18', 2),
    (10, 'Oliver Jones',  NULL,                 'Leeds',     'UK',      '2025-05-05', NULL),
    (11, 'Kavya Rao',     'kavya@example.com',  'Pune',      'India',   '2025-05-21', 6),
    (12, 'Anna Schmidt',  'anna@example.com',   'Berlin',    'Germany', '2025-06-09', NULL);

INSERT INTO categories VALUES
    (1, 'Electronics', NULL),
    (2, 'Home',        NULL),
    (3, 'Computers',   1),
    (4, 'Audio',       1),
    (5, 'Laptops',     3),
    (6, 'Accessories', 3),
    (7, 'Kitchen',     2),
    (8, 'Furniture',   2);

INSERT INTO products VALUES
    (1,  'Laptop Pro 14',     5, 1200.00, 15,  '{"brand": "Nova", "ram_gb": 16, "colors": ["silver", "black"]}'),
    (2,  'Laptop Air 13',     5, 850.00,  30,  '{"brand": "Nova", "ram_gb": 8, "colors": ["silver"]}'),
    (3,  'Wireless Mouse',    6, 25.00,   200, '{"brand": "Clicko", "wireless": true, "colors": ["black", "white"]}'),
    (4,  'Keyboard',          6, 45.00,   120, '{"brand": "Clicko", "wireless": false}'),
    (5,  'USB-C Cable',       6, 10.00,   500, '{"length_m": 2}'),
    (6,  'Headphones',        4, 150.00,  60,  '{"brand": "Sonik", "wireless": true, "colors": ["black", "blue"]}'),
    (7,  'Bluetooth Speaker', 4, 80.00,   0,   '{"brand": "Sonik", "wireless": true}'),
    (8,  'Coffee Maker',      7, 95.00,   40,  '{"brand": "Brewly", "cups": 10}'),
    (9,  'Blender',           7, 60.00,   25,  '{"brand": "Brewly", "watts": 700}'),
    (10, 'Desk',              8, 240.00,  12,  '{"material": "oak"}'),
    (11, 'Office Chair',      8, 180.00,  18,  '{"material": "mesh", "colors": ["black", "grey"]}'),
    (12, 'Desk Lamp',         8, 35.00,   75,  '{}');

INSERT INTO orders VALUES
    (101, 1,  '2025-07-01 09:15', 'delivered'),
    (102, 2,  '2025-07-02 11:40', 'delivered'),
    (103, 3,  '2025-07-05 18:05', 'delivered'),
    (104, 1,  '2025-07-11 08:30', 'delivered'),
    (105, 4,  '2025-07-15 14:20', 'cancelled'),
    (106, 5,  '2025-07-20 20:10', 'delivered'),
    (107, 2,  '2025-07-28 10:00', 'delivered'),
    (108, 6,  '2025-08-01 12:45', 'delivered'),
    (109, 1,  '2025-08-03 09:05', 'delivered'),
    (110, 7,  '2025-08-09 16:30', 'delivered'),
    (111, 9,  '2025-08-12 19:55', 'cancelled'),
    (112, 3,  '2025-08-18 07:50', 'delivered'),
    (113, 4,  '2025-08-21 13:15', 'delivered'),
    (114, 8,  '2025-08-27 21:40', 'delivered'),
    (115, 1,  '2025-09-02 10:25', 'delivered'),
    (116, 5,  '2025-09-06 15:00', 'delivered'),
    (117, 9,  '2025-09-10 09:30', 'delivered'),
    (118, 2,  '2025-09-14 17:45', 'shipped'),
    (119, 11, '2025-09-19 11:10', 'delivered'),
    (120, 7,  '2025-09-23 08:00', 'shipped'),
    (121, 3,  '2025-09-25 19:20', 'shipped'),
    (122, 1,  '2025-09-28 12:00', 'pending'),
    (123, 6,  '2025-09-29 22:15', 'pending'),
    (124, 4,  '2025-09-30 09:45', 'pending');

INSERT INTO order_items VALUES
    (101, 1, 1, 1200.00), (101, 3, 1, 25.00),
    (102, 6, 1, 150.00),
    (103, 2, 1, 850.00),  (103, 4, 1, 45.00),  (103, 5, 2, 10.00),
    (104, 8, 1, 95.00),
    (105, 10, 1, 240.00),
    (106, 11, 2, 180.00), (106, 12, 1, 35.00),
    (107, 3, 2, 25.00),   (107, 5, 3, 10.00),
    (108, 9, 1, 60.00),
    (109, 6, 1, 140.00),  (109, 5, 1, 10.00),
    (110, 1, 1, 1150.00),
    (111, 7, 1, 80.00),
    (112, 10, 1, 240.00), (112, 11, 1, 180.00),
    (113, 2, 1, 850.00),
    (114, 4, 1, 45.00),   (114, 3, 1, 25.00),
    (115, 12, 2, 35.00),
    (116, 6, 1, 150.00),  (116, 8, 1, 95.00),
    (117, 2, 1, 820.00),  (117, 3, 1, 25.00),
    (118, 1, 1, 1200.00),
    (119, 9, 1, 60.00),   (119, 8, 1, 95.00),
    (120, 11, 1, 180.00),
    (121, 6, 2, 150.00),
    (122, 4, 1, 45.00),   (122, 5, 2, 10.00),
    (123, 3, 1, 25.00),
    (124, 10, 1, 240.00), (124, 12, 1, 35.00);

INSERT INTO payments VALUES
    (1,  101, 'card',   1000.00, '2025-07-01 09:16'),
    (2,  101, 'wallet', 225.00,  '2025-07-01 09:17'),
    (3,  102, 'upi',    150.00,  '2025-07-02 11:41'),
    (4,  103, 'card',   915.00,  '2025-07-05 18:07'),
    (5,  104, 'upi',    95.00,   '2025-07-11 08:31'),
    (6,  106, 'paypal', 395.00,  '2025-07-20 20:12'),
    (7,  107, 'upi',    80.00,   '2025-07-28 10:01'),
    (8,  108, 'card',   60.00,   '2025-08-01 12:46'),
    (9,  109, 'upi',    150.00,  '2025-08-03 09:06'),
    (10, 110, 'card',   650.00,  '2025-08-09 16:31'),
    (11, 110, 'card',   500.00,  '2025-08-10 09:00'),
    (12, 112, 'card',   420.00,  '2025-08-18 07:52'),
    (13, 113, 'paypal', 850.00,  '2025-08-21 13:16'),
    (14, 114, 'paypal', 70.00,   '2025-08-27 21:41'),
    (15, 115, 'upi',    70.00,   '2025-09-02 10:26'),
    (16, 116, 'card',   245.00,  '2025-09-06 15:02'),
    (17, 117, 'upi',    845.00,  '2025-09-10 09:31'),
    (18, 118, 'card',   1200.00, '2025-09-14 17:46'),
    (19, 119, 'upi',    155.00,  '2025-09-19 11:11'),
    (20, 120, 'card',   180.00,  '2025-09-23 08:01'),
    (21, 121, 'card',   300.00,  '2025-09-25 19:21');

INSERT INTO departments VALUES
    (10, 'Engineering'),
    (20, 'Sales'),
    (30, 'Support'),
    (40, 'Legal');

INSERT INTO employees VALUES
    (1,  'Nisha Kulkarni', 10,   NULL, 180000, '2019-04-01'),
    (2,  'David Clark',    10,   1,    130000, '2020-06-15'),
    (3,  'Arjun Mehta',    10,   2,    95000,  '2021-09-01'),
    (4,  'Sofia Rossi',    10,   2,    95000,  '2022-01-10'),
    (5,  'Tom Becker',     20,   1,    120000, '2020-02-20'),
    (6,  'Isha Desai',     20,   5,    70000,  '2022-07-05'),
    (7,  'Carlos Diaz',    20,   5,    65000,  '2023-03-13'),
    (8,  'Grace Lee',      30,   1,    90000,  '2021-01-25'),
    (9,  'Rohan Gupta',    30,   8,    52000,  '2023-08-21'),
    (10, 'Mia Fischer',    NULL, 1,    60000,  '2024-11-04');

ANALYZE;
