-- Практична робота №19. Створення бази даних у PostgreSQL
-- Варіант 3. База даних: autosalon_db


-- =====================================================
-- Завдання 1. Створення бази даних
-- =====================================================
-- Виконується окремо (на базі postgres), після цього відкрити Query Tool на autosalon_db
-- CREATE DATABASE autosalon_db;

-- =====================================================
-- Завдання 2. Переклад трьох CREATE TABLE
-- =====================================================
-- Примітки до типів:
--   SQLite REAL має 8 байтів, тому в PostgreSQL йому відповідає DOUBLE PRECISION.
--   Дати з SQLite (TEXT у форматі РРРР-ММ-ДД) перенесено в тип DATE.
--   PostgreSQL 16 підтримує лише STORED згенеровані стовпці;
--   прапорець is_sold має природний тип BOOLEAN.

CREATE TABLE cars (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    brand TEXT NOT NULL,
    model TEXT NOT NULL,
    year INTEGER,
    price DOUBLE PRECISION CHECK (price > 0),
    status TEXT NOT NULL DEFAULT 'в наявності',
    price_with_discount NUMERIC(12,2)
        GENERATED ALWAYS AS (ROUND((price * 0.95)::numeric, 2)) STORED,
    is_sold BOOLEAN
        GENERATED ALWAYS AS (status = 'продано') STORED
);
-- Результат:
--   CREATE TABLE

CREATE TABLE customers (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL,
    phone TEXT NOT NULL UNIQUE,
    city TEXT NOT NULL
);
-- Результат:
--   CREATE TABLE

CREATE TABLE sales (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    car_id INTEGER NOT NULL REFERENCES cars(id) ON DELETE RESTRICT,
    customer_id INTEGER REFERENCES customers(id) ON DELETE SET NULL,
    sale_date DATE NOT NULL DEFAULT CURRENT_DATE,
    sale_price DOUBLE PRECISION NOT NULL
);
-- Результат:
--   CREATE TABLE

-- =====================================================
-- Завдання 3. Перенесення даних із CSV
-- =====================================================
-- Порядок імпорту: cars -> customers -> sales.
-- pgAdmin: правий клік на таблиці -> Import/Export Data -> Import,
-- Format: csv, Encoding: UTF8, Header: увімкнено.
-- Для cars на вкладці Columns прибрати price_with_discount та is_sold.

-- Еквівалент у psql: \copy cars (id, brand, model, year, price, status) FROM 'cars.csv' WITH (FORMAT csv, HEADER true)
-- Результат: COPY 23

-- Еквівалент у psql: \copy customers (id, name, phone, city) FROM 'customers.csv' WITH (FORMAT csv, HEADER true)
-- Результат: COPY 7

-- Еквівалент у psql: \copy sales (id, car_id, customer_id, sale_date, sale_price) FROM 'sales.csv' WITH (FORMAT csv, HEADER true)
-- Результат: COPY 12

-- =====================================================
-- Завдання 4. Виправлення лічильників id
-- =====================================================

SELECT setval(pg_get_serial_sequence('cars', 'id'), (SELECT MAX(id) FROM cars));
-- Результат:
--    setval
--   --------
--        23
--   (1 row)

SELECT setval(pg_get_serial_sequence('customers', 'id'), (SELECT MAX(id) FROM customers));
-- Результат:
--    setval
--   --------
--         8
--   (1 row)

SELECT setval(pg_get_serial_sequence('sales', 'id'), (SELECT MAX(id) FROM sales));
-- Результат:
--    setval
--   --------
--        12
--   (1 row)

-- Максимальний id був 23, очікується 24
INSERT INTO cars (brand, model, year, price)
VALUES ('Тест', 'Перевірка id', 2026, 100000)
RETURNING id, brand, model, status, price_with_discount, is_sold;
-- Результат:
--    id | brand |    model     |   status    | price_with_discount | is_sold
--   ----+-------+--------------+-------------+---------------------+---------
--    24 | Тест  | Перевірка id | в наявності |            95000.00 | f
--   (1 row)
--   INSERT 0 1

-- Максимальний id був 8, очікується 9
INSERT INTO customers (name, phone, city)
VALUES ('Тестовий клієнт', '+380000000019', 'Київ')
RETURNING id, name;
-- Результат:
--    id |      name
--   ----+-----------------
--     9 | Тестовий клієнт
--   (1 row)
--   INSERT 0 1

-- Максимальний id був 12, очікується 13
INSERT INTO sales (car_id, customer_id, sale_price)
VALUES (24, 9, 100000)
RETURNING id, car_id, customer_id, sale_price;
-- Результат:
--    id | car_id | customer_id | sale_price
--   ----+--------+-------------+------------
--    13 |     24 |           9 |     100000
--   (1 row)
--   INSERT 0 1

-- =====================================================
-- Завдання 5. Перевірка цілісності перенесення
-- =====================================================

-- SQLite: 23; у PostgreSQL очікується 23 + 1 тестовий = 24. Збігається
SELECT COUNT(*) FROM cars;
-- Результат:
--    count
--   -------
--       24
--   (1 row)

-- SQLite: 7; у PostgreSQL очікується 7 + 1 тестовий = 8. Збігається
SELECT COUNT(*) FROM customers;
-- Результат:
--    count
--   -------
--        8
--   (1 row)

-- SQLite: 12; у PostgreSQL очікується 12 + 1 тестовий = 13. Збігається
SELECT COUNT(*) FROM sales;
-- Результат:
--    count
--   -------
--       13
--   (1 row)

-- Свідома помилка: автомобіля з id = 999 не існує
INSERT INTO sales (car_id, customer_id, sale_price)
VALUES (999, 2, 500000);
-- Результат:
--   ERROR:  insert or update on table "sales" violates foreign key constraint "sales_car_id_fkey"
--   DETAIL:  Key (car_id)=(999) is not present in table "cars".
