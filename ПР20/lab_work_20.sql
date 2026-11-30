-- Практична робота №20. Створення та застосування Views у PostgreSQL
-- Варіант 3. База даних: autosalon_db


-- =====================================================
-- Завдання 1. Подання-фільтр: автомобілі в наявності
-- =====================================================

CREATE VIEW cars_available AS
SELECT id, brand, model, year, price
FROM cars
WHERE status = 'в наявності';
-- Результат:
--   CREATE VIEW

SELECT * FROM cars_available ORDER BY id;
-- Результат:
--    id |  brand  |     model     | year |  price
--   ----+---------+---------------+------+---------
--     3 | Skoda   | Octavia       | 2023 |  800000
--     7 | Toyota  | RAV4          | 2023 | 1150000
--     8 | Skoda   | Kodiaq        | 2022 | 1050000
--    10 | Renault | Megane        | 2021 |  680000
--    12 | Kia     | Ceed          | 2023 |  790000
--    13 | Ford    | Kuga          | 2021 |  870000
--    15 | Peugeot | 3008          | 2022 |  990000
--    17 | Volvo   | XC60          | 2023 |    NULL
--    18 | Subaru  | Forester      | 2022 | 1100000
--    21 | Toyota  | Camry         | 2023 | 1350000
--    22 | Honda   | CR-V          | 2022 | 1190000
--    23 | BMW     | X3, xDrive20d | 2021 | 1650000
--    24 | Тест    | Перевірка id  | 2026 |  100000
--   (13 rows)

-- =====================================================
-- Завдання 2. Подання завжди актуальне
-- =====================================================

-- ДО вставки
SELECT * FROM cars_available WHERE id >= 22 ORDER BY id;
-- Результат:
--    id | brand |     model     | year |  price
--   ----+-------+---------------+------+---------
--    22 | Honda | CR-V          | 2022 | 1190000
--    23 | BMW   | X3, xDrive20d | 2021 | 1650000
--    24 | Тест  | Перевірка id  | 2026 |  100000
--   (3 rows)

SELECT COUNT(*) FROM cars_available;
-- Результат:
--    count
--   -------
--       13
--   (1 row)

INSERT INTO cars (brand, model, year, price, status)
VALUES ('Mazda', 'CX-5', 2023, 1250000, 'в наявності');
-- Результат:
--   INSERT 0 1

-- ПІСЛЯ вставки
SELECT * FROM cars_available WHERE id >= 22 ORDER BY id;
-- Результат:
--    id | brand |     model     | year |  price
--   ----+-------+---------------+------+---------
--    22 | Honda | CR-V          | 2022 | 1190000
--    23 | BMW   | X3, xDrive20d | 2021 | 1650000
--    24 | Тест  | Перевірка id  | 2026 |  100000
--    25 | Mazda | CX-5          | 2023 | 1250000
--   (4 rows)

SELECT COUNT(*) FROM cars_available;
-- Результат:
--    count
--   -------
--       14
--   (1 row)

-- =====================================================
-- Завдання 3. Запис через просте подання
-- =====================================================

INSERT INTO cars_available (brand, model, year, price)
VALUES ('Kia', 'Sportage', 2024, 1180000);
-- Результат:
--   INSERT 0 1

-- Перевірка в базовій таблиці
SELECT id, brand, model, year, price, status, price_with_discount, is_sold
FROM cars
WHERE model = 'Sportage';
-- Результат:
--    id | brand |  model   | year |  price  |   status    | price_with_discount | is_sold
--   ----+-------+----------+------+---------+-------------+---------------------+---------
--    26 | Kia   | Sportage | 2024 | 1180000 | в наявності |          1121000.00 | f
--   (1 row)

-- Звідки взявся статус
SELECT column_name, column_default
FROM information_schema.columns
WHERE table_name = 'cars' AND column_name = 'status';
-- Результат:
--    column_name |   column_default
--   -------------+---------------------
--    status      | 'в наявності'::text
--   (1 row)

-- Додаткова перевірка: значення з WHERE не підставляється. Зміни скасовуються ROLLBACK
BEGIN;
CREATE VIEW cars_sold_demo AS
SELECT id, brand, model FROM cars WHERE status = 'продано';
INSERT INTO cars_sold_demo (brand, model) VALUES ('Демо', 'Перевірка');
SELECT brand, model, status FROM cars WHERE brand = 'Демо';
SELECT COUNT(*) AS visible_in_view FROM cars_sold_demo WHERE brand = 'Демо';
ROLLBACK;
-- Результат:
--   BEGIN
--   CREATE VIEW
--   INSERT 0 1
--    brand |   model   |   status
--   -------+-----------+-------------
--    Демо  | Перевірка | в наявності
--   (1 row)
--    visible_in_view
--   -----------------
--                  0
--   (1 row)
--   ROLLBACK

-- =====================================================
-- Завдання 4. Матеріалізоване подання і REFRESH
-- =====================================================

CREATE MATERIALIZED VIEW cars_available_mat AS
SELECT id, brand, model, year, price
FROM cars
WHERE status = 'в наявності';
-- Результат:
--   SELECT 15

-- Одразу після створення
SELECT (SELECT COUNT(*) FROM cars_available) AS view_count,
       (SELECT COUNT(*) FROM cars_available_mat) AS mat_view_count;
-- Результат:
--    view_count | mat_view_count
--   ------------+----------------
--            15 |             15
--   (1 row)

INSERT INTO cars (brand, model, year, price, status)
VALUES ('Skoda', 'Fabia', 2024, 640000, 'в наявності');
-- Результат:
--   INSERT 0 1

-- Після INSERT, ДО REFRESH
SELECT (SELECT COUNT(*) FROM cars_available) AS view_count,
       (SELECT COUNT(*) FROM cars_available_mat) AS mat_view_count;
-- Результат:
--    view_count | mat_view_count
--   ------------+----------------
--            16 |             15
--   (1 row)

REFRESH MATERIALIZED VIEW cars_available_mat;
-- Результат:
--   REFRESH MATERIALIZED VIEW

-- ПІСЛЯ REFRESH
SELECT (SELECT COUNT(*) FROM cars_available) AS view_count,
       (SELECT COUNT(*) FROM cars_available_mat) AS mat_view_count;
-- Результат:
--    view_count | mat_view_count
--   ------------+----------------
--            16 |             16
--   (1 row)

-- =====================================================
-- Завдання 5. CREATE OR REPLACE VIEW: додано колонку status у кінець
-- =====================================================

CREATE OR REPLACE VIEW cars_available AS
SELECT id, brand, model, year, price, status
FROM cars
WHERE status = 'в наявності';
-- Результат:
--   CREATE VIEW

SELECT * FROM cars_available ORDER BY id;
-- Результат:
--    id |  brand  |     model     | year |  price  |   status
--   ----+---------+---------------+------+---------+-------------
--     3 | Skoda   | Octavia       | 2023 |  800000 | в наявності
--     7 | Toyota  | RAV4          | 2023 | 1150000 | в наявності
--     8 | Skoda   | Kodiaq        | 2022 | 1050000 | в наявності
--    10 | Renault | Megane        | 2021 |  680000 | в наявності
--    12 | Kia     | Ceed          | 2023 |  790000 | в наявності
--    13 | Ford    | Kuga          | 2021 |  870000 | в наявності
--    15 | Peugeot | 3008          | 2022 |  990000 | в наявності
--    17 | Volvo   | XC60          | 2023 |    NULL | в наявності
--    18 | Subaru  | Forester      | 2022 | 1100000 | в наявності
--    21 | Toyota  | Camry         | 2023 | 1350000 | в наявності
--    22 | Honda   | CR-V          | 2022 | 1190000 | в наявності
--    23 | BMW     | X3, xDrive20d | 2021 | 1650000 | в наявності
--    24 | Тест    | Перевірка id  | 2026 |  100000 | в наявності
--    25 | Mazda   | CX-5          | 2023 | 1250000 | в наявності
--    26 | Kia     | Sportage      | 2024 | 1180000 | в наявності
--    28 | Skoda   | Fabia         | 2024 |  640000 | в наявності
--   (16 rows)

-- =====================================================
-- Завдання 6. Які подання можна змінювати
-- =====================================================

-- LEFT JOIN, бо customer_id може бути NULL
CREATE VIEW sales_details AS
SELECT s.id, s.sale_date, s.sale_price, c.brand, c.model,
       cu.name AS customer_name
FROM sales s
JOIN cars c ON c.id = s.car_id
LEFT JOIN customers cu ON cu.id = s.customer_id;
-- Результат:
--   CREATE VIEW

SELECT * FROM sales_details ORDER BY id;
-- Результат:
--    id | sale_date  | sale_price |   brand    |    model     |   customer_name
--   ----+------------+------------+------------+--------------+-------------------
--     1 | 2026-08-01 |     720000 | Toyota     | Corolla      | NULL
--     2 | 2026-08-03 |     650000 | Volkswagen | Golf         | Олена Коваленко
--     3 | 2026-08-05 |     780000 | Skoda      | Octavia      | Андрій Мельник
--     4 | 2026-08-07 |     580000 | Renault    | Duster       | Марія Шевченко
--     5 | 2026-08-10 |     950000 | Hyundai    | Tucson       | Дмитро Бондаренко
--     6 | 2026-08-12 |     490000 | Ford       | Focus        | Наталія Ткаченко
--     7 | 2026-08-15 |     715000 | Toyota     | Corolla      | Андрій Мельник
--     8 | 2026-08-18 |     775000 | Skoda      | Octavia      | NULL
--     9 | 2026-08-20 |     575000 | Renault    | Duster       | Дмитро Бондаренко
--    10 | 2026-08-22 |     940000 | Hyundai    | Tucson       | Олена Коваленко
--    11 | 2026-11-10 |     850000 | Toyota     | Corolla      | Олена Коваленко
--    12 | 2026-11-10 |     850000 | Toyota     | Corolla      | Олена Коваленко
--    13 | 2026-11-30 |     100000 | Тест       | Перевірка id | Тестовий клієнт
--   (13 rows)

-- Очікується помилка
INSERT INTO sales_details (sale_date, sale_price, brand, model, customer_name)
VALUES ('2026-11-30', 800000, 'Skoda', 'Octavia', 'Олена Коваленко');
-- Результат:
--   ERROR:  cannot insert into view "sales_details"
--   DETAIL:  Views that do not select from a single table or view are not automatically updatable.
--   HINT:  To enable inserting into the view, provide an INSTEAD OF INSERT trigger or an unconditional ON INSERT DO INSTEAD rule.

CREATE OR REPLACE VIEW cars_available AS
SELECT id, brand, model, year, price, status
FROM cars
WHERE status = 'в наявності'
WITH CHECK OPTION;
-- Результат:
--   CREATE VIEW

-- Рядок відповідає умові WHERE
INSERT INTO cars_available (brand, model, year, price, status)
VALUES ('Honda', 'Civic', 2024, 990000, 'в наявності');
-- Результат:
--   INSERT 0 1

-- Рядок НЕ відповідає умові WHERE
INSERT INTO cars_available (brand, model, year, price, status)
VALUES ('Honda', 'Jazz', 2023, 720000, 'продано');
-- Результат:
--   ERROR:  new row violates check option for view "cars_available"
--   DETAIL:  Failing row contains (30, Honda, Jazz, 2023, 720000, продано, 684000.00, t).

-- Перевірка: додано лише Civic
SELECT id, brand, model, status
FROM cars
WHERE brand = 'Honda' AND model IN ('Civic', 'Jazz');
-- Результат:
--    id | brand | model |   status
--   ----+-------+-------+-------------
--    29 | Honda | Civic | в наявності
--   (1 row)
