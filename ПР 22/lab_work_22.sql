-- Практична робота №22. Створення процедур у PostgreSQL
-- Варіант 5. База даних: autosalon_db


-- =====================================================
-- Завдання 1. Процедура для атомарної пари: продаж автомобіля
-- =====================================================

CREATE OR REPLACE PROCEDURE register_sale(
    p_car_id INTEGER, p_customer_id INTEGER, p_sale_price DOUBLE PRECISION)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO sales (car_id, customer_id, sale_date, sale_price)
    VALUES (p_car_id, p_customer_id, CURRENT_DATE, p_sale_price);

    UPDATE cars SET status = 'продано' WHERE id = p_car_id;
END;
$$;
-- Результат:
--   CREATE PROCEDURE

-- Стан ДО виклику
SELECT id, brand, model, price, status, is_sold FROM cars WHERE id = 7;
SELECT * FROM sales WHERE car_id = 7 ORDER BY id;
-- Результат:
--    id | brand  | model |  price  |   status    | is_sold
--   ----+--------+-------+---------+-------------+---------
--     7 | Toyota | RAV4  | 1150000 | в наявності | f
--   (1 row)
--    id | car_id | customer_id | sale_date | sale_price
--   ----+--------+-------------+-----------+------------
--   (0 rows)

CALL register_sale(7, 3, 1150000);
-- Результат:
--   CALL

-- Стан ПІСЛЯ виклику
SELECT id, brand, model, price, status, is_sold FROM cars WHERE id = 7;
SELECT * FROM sales WHERE car_id = 7 ORDER BY id;
-- Результат:
--    id | brand  | model |  price  | status  | is_sold
--   ----+--------+-------+---------+---------+---------
--     7 | Toyota | RAV4  | 1150000 | продано | t
--   (1 row)
--    id | car_id | customer_id | sale_date  | sale_price
--   ----+--------+-------------+------------+------------
--    15 |      7 |           3 | 2026-11-30 |    1150000
--   (1 row)

-- =====================================================
-- Завдання 2. Свідомі помилки виклику
-- =====================================================

SELECT register_sale(7, 3, 1150000);
-- Результат:
--   ERROR:  register_sale(integer, integer, integer) is a procedure
--   LINE 1: SELECT register_sale(7, 3, 1150000);
--                  ^
--   HINT:  To call a procedure, use CALL.

CALL register_sale(7, 3);
-- Результат:
--   ERROR:  procedure register_sale(integer, integer) does not exist
--   LINE 1: CALL register_sale(7, 3);
--                ^
--   HINT:  No procedure matches the given name and argument types. You might need to add explicit type casts.

-- =====================================================
-- Завдання 3. Перевірка вхідних даних
-- =====================================================

CREATE OR REPLACE PROCEDURE register_sale(
    p_car_id INTEGER, p_customer_id INTEGER, p_sale_price DOUBLE PRECISION)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_car_id IS NULL OR p_customer_id IS NULL THEN
        RAISE EXCEPTION 'Потрібно вказати авто і клієнта (авто %, клієнт %)', p_car_id, p_customer_id;
    END IF;

    IF p_sale_price IS NULL OR p_sale_price <= 0 THEN
        RAISE EXCEPTION 'Ціна продажу має бути додатною (авто %, отримано %)', p_car_id, p_sale_price;
    END IF;

    INSERT INTO sales (car_id, customer_id, sale_date, sale_price)
    VALUES (p_car_id, p_customer_id, CURRENT_DATE, p_sale_price);

    UPDATE cars SET status = 'продано' WHERE id = p_car_id;
END;
$$;
-- Результат:
--   CREATE PROCEDURE

-- Коректні дані: стан ДО
SELECT id, brand, model, price, status, is_sold FROM cars WHERE id = 8;
SELECT * FROM sales WHERE car_id = 8 ORDER BY id;
-- Результат:
--    id | brand | model  |  price  |   status    | is_sold
--   ----+-------+--------+---------+-------------+---------
--     8 | Skoda | Kodiaq | 1050000 | в наявності | f
--   (1 row)
--    id | car_id | customer_id | sale_date | sale_price
--   ----+--------+-------------+-----------+------------
--   (0 rows)

CALL register_sale(8, 4, 1040000);
-- Результат:
--   CALL

-- Коректні дані: стан ПІСЛЯ
SELECT id, brand, model, price, status, is_sold FROM cars WHERE id = 8;
SELECT * FROM sales WHERE car_id = 8 ORDER BY id;
-- Результат:
--    id | brand | model  |  price  | status  | is_sold
--   ----+-------+--------+---------+---------+---------
--     8 | Skoda | Kodiaq | 1050000 | продано | t
--   (1 row)
--    id | car_id | customer_id | sale_date  | sale_price
--   ----+--------+-------------+------------+------------
--    16 |      8 |           4 | 2026-11-30 |    1040000
--   (1 row)

-- Некоректні дані: стан ДО
SELECT id, brand, model, price, status, is_sold FROM cars WHERE id = 10;
SELECT * FROM sales WHERE car_id = 10 ORDER BY id;
-- Результат:
--    id |  brand  | model  | price  |   status    | is_sold
--   ----+---------+--------+--------+-------------+---------
--    10 | Renault | Megane | 680000 | в наявності | f
--   (1 row)
--    id | car_id | customer_id | sale_date | sale_price
--   ----+--------+-------------+-----------+------------
--   (0 rows)

CALL register_sale(10, 5, -5000);
-- Результат:
--   ERROR:  Ціна продажу має бути додатною (авто 10, отримано -5000)
--   CONTEXT:  PL/pgSQL function register_sale(integer,integer,double precision) line 8 at RAISE

-- Після помилки обидві таблиці не змінилися
SELECT id, brand, model, price, status, is_sold FROM cars WHERE id = 10;
SELECT * FROM sales WHERE car_id = 10 ORDER BY id;
-- Результат:
--    id |  brand  | model  | price  |   status    | is_sold
--   ----+---------+--------+--------+-------------+---------
--    10 | Renault | Megane | 680000 | в наявності | f
--   (1 row)
--    id | car_id | customer_id | sale_date | sale_price
--   ----+--------+-------------+-----------+------------
--   (0 rows)

-- =====================================================
-- Завдання 4. Процедура з OUT-параметром
-- =====================================================

CREATE OR REPLACE PROCEDURE register_sale_ret(
    p_car_id INTEGER, p_customer_id INTEGER, p_sale_price DOUBLE PRECISION,
    OUT p_sale_id INTEGER)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_car_id IS NULL OR p_customer_id IS NULL THEN
        RAISE EXCEPTION 'Потрібно вказати авто і клієнта (авто %, клієнт %)', p_car_id, p_customer_id;
    END IF;

    IF p_sale_price IS NULL OR p_sale_price <= 0 THEN
        RAISE EXCEPTION 'Ціна продажу має бути додатною (авто %, отримано %)', p_car_id, p_sale_price;
    END IF;

    INSERT INTO sales (car_id, customer_id, sale_date, sale_price)
    VALUES (p_car_id, p_customer_id, CURRENT_DATE, p_sale_price)
    RETURNING id INTO p_sale_id;

    UPDATE cars SET status = 'продано' WHERE id = p_car_id;
END;
$$;
-- Результат:
--   CREATE PROCEDURE

-- Стан ДО
SELECT id, brand, model, price, status, is_sold FROM cars WHERE id = 12;
SELECT * FROM sales WHERE car_id = 12 ORDER BY id;
-- Результат:
--    id | brand | model | price  |   status    | is_sold
--   ----+-------+-------+--------+-------------+---------
--    12 | Kia   | Ceed  | 790000 | в наявності | f
--   (1 row)
--    id | car_id | customer_id | sale_date | sale_price
--   ----+--------+-------------+-----------+------------
--   (0 rows)

CALL register_sale_ret(12, 5, 780000, NULL);
-- Результат:
--    p_sale_id
--   -----------
--           17
--   (1 row)

-- Порівняння з поверненим p_sale_id
SELECT MAX(id) FROM sales;
-- Результат:
--    max
--   -----
--     17
--   (1 row)

-- Стан ПІСЛЯ
SELECT id, brand, model, price, status, is_sold FROM cars WHERE id = 12;
SELECT * FROM sales WHERE car_id = 12 ORDER BY id;
-- Результат:
--    id | brand | model | price  | status  | is_sold
--   ----+-------+-------+--------+---------+---------
--    12 | Kia   | Ceed  | 790000 | продано | t
--   (1 row)
--    id | car_id | customer_id | sale_date  | sale_price
--   ----+--------+-------------+------------+------------
--    17 |     12 |           5 | 2026-11-30 |     780000
--   (1 row)

\df register_sale*
-- Результат:
--                                                                          List of functions
--    Schema |       Name        | Result data type |                                          Argument data types                                           | Type
--   --------+-------------------+------------------+--------------------------------------------------------------------------------------------------------+------
--    public | register_sale     |                  | IN p_car_id integer, IN p_customer_id integer, IN p_sale_price double precision                        | proc
--    public | register_sale_ret |                  | IN p_car_id integer, IN p_customer_id integer, IN p_sale_price double precision, OUT p_sale_id integer | proc
--   (2 rows)
