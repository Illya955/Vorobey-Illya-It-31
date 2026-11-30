-- Практична робота №21. Написання функцій у PostgreSQL
-- Варіант 5. База даних: autosalon_db


-- =====================================================
-- Завдання 1. Скалярна функція з обчисленням: щомісячний платіж
-- =====================================================

CREATE OR REPLACE FUNCTION monthly_payment(p_price DOUBLE PRECISION)
RETURNS NUMERIC AS $$
BEGIN
    -- перший внесок 30%, решта 70% рівними частинами на 24 місяці
    RETURN ROUND((p_price * 0.7 / 24)::numeric, 2);
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

SELECT id, brand, model, price, monthly_payment(price) AS payment
FROM cars
ORDER BY id;
-- Результат:
--    id |     brand     |     model     |  price  | payment
--   ----+---------------+---------------+---------+----------
--     1 | Toyota        | Corolla       |  730000 | 21291.67
--     2 | Volkswagen    | Golf          |  650000 | 18958.33
--     3 | Skoda         | Octavia       |  800000 | 23333.33
--     4 | Renault       | Duster        |  580000 | 16916.67
--     5 | Hyundai       | Tucson        |  950000 | 27708.33
--     6 | Ford          | Focus         |  490000 | 14291.67
--     7 | Toyota        | RAV4          | 1150000 | 33541.67
--     8 | Skoda         | Kodiaq        | 1050000 | 30625.00
--     9 | Volkswagen    | Tiguan        | 1280000 | 37333.33
--    10 | Renault       | Megane        |  680000 | 19833.33
--    11 | Hyundai       | Elantra       |  820000 | 23916.67
--    12 | Kia           | Ceed          |  790000 | 23041.67
--    13 | Ford          | Kuga          |  870000 | 25375.00
--    14 | Mazda         | 3             |  830000 | 24208.33
--    15 | Peugeot       | 3008          |  990000 | 28875.00
--    16 | Mitsubishi    | Outlander     |  820000 | 23916.67
--    17 | Volvo         | XC60          |    NULL |     NULL
--    18 | Subaru        | Forester      | 1100000 | 32083.33
--    19 | Mercedes-Benz | E 200         |    NULL |     NULL
--    20 | Nissan        | Qashqai       |  860000 | 25083.33
--    21 | Toyota        | Camry         | 1350000 | 39375.00
--    22 | Honda         | CR-V          | 1190000 | 34708.33
--    23 | BMW           | X3, xDrive20d | 1650000 | 48125.00
--    24 | Тест          | Перевірка id  |  100000 |  2916.67
--    25 | Mazda         | CX-5          | 1250000 | 36458.33
--    26 | Kia           | Sportage      | 1180000 | 34416.67
--    28 | Skoda         | Fabia         |  640000 | 18666.67
--    29 | Honda         | Civic         |  990000 | 28875.00
--   (28 rows)

-- =====================================================
-- Завдання 2. Скалярна функція з умовною логікою: ціновий сегмент
-- =====================================================

CREATE OR REPLACE FUNCTION price_segment(p_price DOUBLE PRECISION)
RETURNS TEXT AS $$
BEGIN
    IF p_price IS NULL THEN
        RETURN 'ціна не вказана';
    ELSIF p_price < 700000 THEN
        RETURN 'бюджетний';
    ELSIF p_price < 1000000 THEN
        RETURN 'середній';
    ELSE
        RETURN 'преміум';
    END IF;
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

SELECT id, brand, model, price, price_segment(price) AS segment
FROM cars
ORDER BY id;
-- Результат:
--    id |     brand     |     model     |  price  |     segment
--   ----+---------------+---------------+---------+-----------------
--     1 | Toyota        | Corolla       |  730000 | середній
--     2 | Volkswagen    | Golf          |  650000 | бюджетний
--     3 | Skoda         | Octavia       |  800000 | середній
--     4 | Renault       | Duster        |  580000 | бюджетний
--     5 | Hyundai       | Tucson        |  950000 | середній
--     6 | Ford          | Focus         |  490000 | бюджетний
--     7 | Toyota        | RAV4          | 1150000 | преміум
--     8 | Skoda         | Kodiaq        | 1050000 | преміум
--     9 | Volkswagen    | Tiguan        | 1280000 | преміум
--    10 | Renault       | Megane        |  680000 | бюджетний
--    11 | Hyundai       | Elantra       |  820000 | середній
--    12 | Kia           | Ceed          |  790000 | середній
--    13 | Ford          | Kuga          |  870000 | середній
--    14 | Mazda         | 3             |  830000 | середній
--    15 | Peugeot       | 3008          |  990000 | середній
--    16 | Mitsubishi    | Outlander     |  820000 | середній
--    17 | Volvo         | XC60          |    NULL | ціна не вказана
--    18 | Subaru        | Forester      | 1100000 | преміум
--    19 | Mercedes-Benz | E 200         |    NULL | ціна не вказана
--    20 | Nissan        | Qashqai       |  860000 | середній
--    21 | Toyota        | Camry         | 1350000 | преміум
--    22 | Honda         | CR-V          | 1190000 | преміум
--    23 | BMW           | X3, xDrive20d | 1650000 | преміум
--    24 | Тест          | Перевірка id  |  100000 | бюджетний
--    25 | Mazda         | CX-5          | 1250000 | преміум
--    26 | Kia           | Sportage      | 1180000 | преміум
--    28 | Skoda         | Fabia         |  640000 | бюджетний
--    29 | Honda         | Civic         |  990000 | середній
--   (28 rows)

-- Перевірка граничних значень і NULL
SELECT v.price, price_segment(v.price) AS segment
FROM (VALUES (699999.99::double precision), (700000),
             (999999.99), (1000000), (NULL)) AS v(price);
-- Результат:
--      price   |     segment
--   -----------+-----------------
--    699999.99 | бюджетний
--       700000 | середній
--    999999.99 | середній
--      1000000 | преміум
--         NULL | ціна не вказана
--   (5 rows)

-- =====================================================
-- Завдання 3. Функція, що повертає таблицю
-- =====================================================

CREATE OR REPLACE FUNCTION cars_by_status(p_status TEXT)
RETURNS TABLE(id INTEGER, brand TEXT, model TEXT, price DOUBLE PRECISION) AS $$
BEGIN
    RETURN QUERY
    SELECT c.id, c.brand, c.model, c.price
    FROM cars c
    WHERE c.status = p_status
    ORDER BY c.id;
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

SELECT * FROM cars_by_status('продано');
-- Результат:
--    id |   brand    |   model   |  price
--   ----+------------+-----------+---------
--     1 | Toyota     | Corolla   |  730000
--     2 | Volkswagen | Golf      |  650000
--     9 | Volkswagen | Tiguan    | 1280000
--    11 | Hyundai    | Elantra   |  820000
--    14 | Mazda      | 3         |  830000
--    16 | Mitsubishi | Outlander |  820000
--    20 | Nissan     | Qashqai   |  860000
--   (7 rows)

-- Прямий запит для порівняння
SELECT id, brand, model, price
FROM cars
WHERE status = 'продано'
ORDER BY id;
-- Результат:
--    id |   brand    |   model   |  price
--   ----+------------+-----------+---------
--     1 | Toyota     | Corolla   |  730000
--     2 | Volkswagen | Golf      |  650000
--     9 | Volkswagen | Tiguan    | 1280000
--    11 | Hyundai    | Elantra   |  820000
--    14 | Mazda      | 3         |  830000
--    16 | Mitsubishi | Outlander |  820000
--    20 | Nissan     | Qashqai   |  860000
--   (7 rows)

-- Різниця між двома результатами (очікується 0)
SELECT COUNT(*) AS differences
FROM (
    (SELECT * FROM cars_by_status('продано')
     EXCEPT SELECT id, brand, model, price FROM cars WHERE status = 'продано')
    UNION ALL
    (SELECT id, brand, model, price FROM cars WHERE status = 'продано'
     EXCEPT SELECT * FROM cars_by_status('продано'))
) AS diff;
-- Результат:
--    differences
--   -------------
--              0
--   (1 row)

-- =====================================================
-- Завдання 4. Свідома помилка: COMMIT у функції
-- =====================================================

-- Створення проходить успішно
CREATE OR REPLACE FUNCTION touch_car_with_commit(p_car_id INTEGER)
RETURNS VOID AS $$
BEGIN
    UPDATE cars SET price = price WHERE id = p_car_id;
    COMMIT;
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

-- Помилка під час виклику
SELECT touch_car_with_commit(3);
-- Результат:
--   ERROR:  invalid transaction termination
--   CONTEXT:  PL/pgSQL function touch_car_with_commit(integer) line 4 at COMMIT

-- =====================================================
-- Завдання 5. Функція в WHERE
-- =====================================================

SELECT id, brand, model, price
FROM cars
WHERE price_segment(price) = 'преміум'
ORDER BY id;
-- Результат:
--    id |   brand    |     model     |  price
--   ----+------------+---------------+---------
--     7 | Toyota     | RAV4          | 1150000
--     8 | Skoda      | Kodiaq        | 1050000
--     9 | Volkswagen | Tiguan        | 1280000
--    18 | Subaru     | Forester      | 1100000
--    21 | Toyota     | Camry         | 1350000
--    22 | Honda      | CR-V          | 1190000
--    23 | BMW        | X3, xDrive20d | 1650000
--    25 | Mazda      | CX-5          | 1250000
--    26 | Kia        | Sportage      | 1180000
--   (9 rows)

-- Та сама умова через CASE
SELECT id, brand, model, price
FROM cars
WHERE CASE
          WHEN price IS NULL THEN 'ціна не вказана'
          WHEN price < 700000 THEN 'бюджетний'
          WHEN price < 1000000 THEN 'середній'
          ELSE 'преміум'
      END = 'преміум'
ORDER BY id;
-- Результат:
--    id |   brand    |     model     |  price
--   ----+------------+---------------+---------
--     7 | Toyota     | RAV4          | 1150000
--     8 | Skoda      | Kodiaq        | 1050000
--     9 | Volkswagen | Tiguan        | 1280000
--    18 | Subaru     | Forester      | 1100000
--    21 | Toyota     | Camry         | 1350000
--    22 | Honda      | CR-V          | 1190000
--    23 | BMW        | X3, xDrive20d | 1650000
--    25 | Mazda      | CX-5          | 1250000
--    26 | Kia        | Sportage      | 1180000
--   (9 rows)

-- =====================================================
-- Завдання 6. Точний збіг типів у RETURN QUERY
-- =====================================================

CREATE OR REPLACE FUNCTION cars_count_by_status()
RETURNS TABLE(status TEXT, cars_count INTEGER) AS $$
BEGIN
    RETURN QUERY
    SELECT c.status, COUNT(*) FROM cars c GROUP BY c.status ORDER BY c.status;
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

-- Помилка: COUNT(*) має тип BIGINT
SELECT * FROM cars_count_by_status();
-- Результат:
--   ERROR:  structure of query does not match function result type
--   DETAIL:  Returned type bigint does not match expected type integer in column 2.
--   CONTEXT:  SQL statement "SELECT c.status, COUNT(*) FROM cars c GROUP BY c.status ORDER BY c.status"
--   PL/pgSQL function cars_count_by_status() line 3 at RETURN QUERY

-- Спосіб 1: приведення COUNT(*)::INTEGER
CREATE OR REPLACE FUNCTION cars_count_by_status()
RETURNS TABLE(status TEXT, cars_count INTEGER) AS $$
BEGIN
    RETURN QUERY
    SELECT c.status, COUNT(*)::INTEGER FROM cars c GROUP BY c.status ORDER BY c.status;
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

SELECT * FROM cars_count_by_status();
-- Результат:
--       status     | cars_count
--   ---------------+------------
--    в наявності   |         17
--    зарезервовано |          1
--    продано       |          7
--    тестова зміна |          3
--   (4 rows)

-- Тип результату не можна змінити через CREATE OR REPLACE
DROP FUNCTION cars_count_by_status();
-- Результат:
--   DROP FUNCTION

-- Спосіб 2: тип BIGINT в оголошенні
CREATE FUNCTION cars_count_by_status()
RETURNS TABLE(status TEXT, cars_count BIGINT) AS $$
BEGIN
    RETURN QUERY
    SELECT c.status, COUNT(*) FROM cars c GROUP BY c.status ORDER BY c.status;
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

SELECT * FROM cars_count_by_status();
-- Результат:
--       status     | cars_count
--   ---------------+------------
--    в наявності   |         17
--    зарезервовано |          1
--    продано       |          7
--    тестова зміна |          3
--   (4 rows)

-- Типи інших колонок: TEXT і DOUBLE PRECISION
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'cars' AND column_name IN ('brand', 'model', 'price', 'status')
ORDER BY ordinal_position;
-- Результат:
--    column_name |    data_type
--   -------------+------------------
--    brand       | text
--    model       | text
--    price       | double precision
--    status      | text
--   (4 rows)

-- Перевірка: що буде, якщо оголосити price як REAL
CREATE FUNCTION demo_wrong_price_type()
RETURNS TABLE(price REAL) AS $$
BEGIN
    RETURN QUERY SELECT c.price FROM cars c;
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

SELECT * FROM demo_wrong_price_type();
-- Результат:
--   ERROR:  structure of query does not match function result type
--   DETAIL:  Returned type double precision does not match expected type real in column 1.
--   CONTEXT:  SQL statement "SELECT c.price FROM cars c"
--   PL/pgSQL function demo_wrong_price_type() line 3 at RETURN QUERY

DROP FUNCTION demo_wrong_price_type();
-- Результат:
--   DROP FUNCTION
