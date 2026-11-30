-- Практична робота №23. Транзакції та обробка помилок у процедурах PostgreSQL
-- Варіант 5. База даних: autosalon_db

-- Виконувати команди по одній (у pgAdmin: виділити -> F5), особливо CALL процедур із COMMIT.

-- =====================================================
-- Завдання 1. Процедура бізнес-операції з перевірками
-- =====================================================

CREATE OR REPLACE PROCEDURE sell_car(
    p_car_id INTEGER, p_customer_id INTEGER, p_sale_price DOUBLE PRECISION)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status TEXT;
BEGIN
    IF p_sale_price IS NULL OR p_sale_price <= 0 THEN
        RAISE EXCEPTION 'Ціна продажу має бути додатною, отримано %', p_sale_price;
    END IF;

    SELECT status INTO v_status FROM cars WHERE id = p_car_id FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Автомобіля з id % не існує', p_car_id;
    END IF;

    IF v_status IS DISTINCT FROM 'в наявності' THEN
        RAISE EXCEPTION 'Автомобіль % не можна продати, його статус: %', p_car_id, v_status;
    END IF;

    INSERT INTO sales (car_id, customer_id, sale_date, sale_price)
    VALUES (p_car_id, p_customer_id, CURRENT_DATE, p_sale_price);

    UPDATE cars SET status = 'продано' WHERE id = p_car_id;

    RAISE NOTICE 'Автомобіль % продано клієнту % за %', p_car_id, p_customer_id, p_sale_price;
END;
$$;
-- Результат:
--   CREATE PROCEDURE

-- Успішний виклик: стан ДО
SELECT id, brand, model, price, status FROM cars WHERE id = 13;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id | brand | model | price  |   status
--   ----+-------+-------+--------+-------------
--    13 | Ford  | Kuga  | 870000 | в наявності
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             16 |          17
--   (1 row)

CALL sell_car(13, 6, 870000);
-- Результат:
--   NOTICE:  Автомобіль 13 продано клієнту 6 за 870000
--   CALL

-- Стан ПІСЛЯ
SELECT id, brand, model, price, status FROM cars WHERE id = 13;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id | brand | model | price  | status
--   ----+-------+-------+--------+---------
--    13 | Ford  | Kuga  | 870000 | продано
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

-- Порушення 1 (авто вже продане): стан ДО
SELECT id, brand, model, price, status FROM cars WHERE id = 1;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id | brand  |  model  | price  | status
--   ----+--------+---------+--------+---------
--     1 | Toyota | Corolla | 730000 | продано
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

CALL sell_car(1, 2, 730000);
-- Результат:
--   ERROR:  Автомобіль 1 не можна продати, його статус: продано
--   CONTEXT:  PL/pgSQL function sell_car(integer,integer,double precision) line 16 at RAISE

-- Після помилки нічого не змінилося
SELECT id, brand, model, price, status FROM cars WHERE id = 1;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id | brand  |  model  | price  | status
--   ----+--------+---------+--------+---------
--     1 | Toyota | Corolla | 730000 | продано
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

-- Порушення 2 (авто не існує): стан ДО
SELECT id, brand, model, price, status FROM cars WHERE id = 999;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id | brand | model | price | status
--   ----+-------+-------+-------+--------
--   (0 rows)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

CALL sell_car(999, 2, 500000);
-- Результат:
--   ERROR:  Автомобіля з id 999 не існує
--   CONTEXT:  PL/pgSQL function sell_car(integer,integer,double precision) line 12 at RAISE

-- Після помилки нічого не змінилося
SELECT id, brand, model, price, status FROM cars WHERE id = 999;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id | brand | model | price | status
--   ----+-------+-------+-------+--------
--   (0 rows)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

-- Порушення 3 (від'ємна ціна): стан ДО
SELECT id, brand, model, price, status FROM cars WHERE id = 15;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id |  brand  | model | price  |   status
--   ----+---------+-------+--------+-------------
--    15 | Peugeot | 3008  | 990000 | в наявності
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

CALL sell_car(15, 2, -100);
-- Результат:
--   ERROR:  Ціна продажу має бути додатною, отримано -100
--   CONTEXT:  PL/pgSQL function sell_car(integer,integer,double precision) line 6 at RAISE

-- Після помилки нічого не змінилося
SELECT id, brand, model, price, status FROM cars WHERE id = 15;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id |  brand  | model | price  |   status
--   ----+---------+-------+--------+-------------
--    15 | Peugeot | 3008  | 990000 | в наявності
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

-- =====================================================
-- Завдання 2. Зрозуміле повідомлення замість системної помилки
-- =====================================================

-- Стан ДО
SELECT id, brand, model, price, status FROM cars WHERE id = 15;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id |  brand  | model | price  |   status
--   ----+---------+-------+--------+-------------
--    15 | Peugeot | 3008  | 990000 | в наявності
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

-- Системна помилка зовнішнього ключа
CALL sell_car(15, 99, 990000);
-- Результат:
--   ERROR:  insert or update on table "sales" violates foreign key constraint "sales_customer_id_fkey"
--   DETAIL:  Key (customer_id)=(99) is not present in table "customers".
--   CONTEXT:  SQL statement "INSERT INTO sales (car_id, customer_id, sale_date, sale_price)
--       VALUES (p_car_id, p_customer_id, CURRENT_DATE, p_sale_price)"
--   PL/pgSQL function sell_car(integer,integer,double precision) line 19 at SQL statement

SELECT id, brand, model, price, status FROM cars WHERE id = 15;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id |  brand  | model | price  |   status
--   ----+---------+-------+--------+-------------
--    15 | Peugeot | 3008  | 990000 | в наявності
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

-- INSERT загорнуто в блок з EXCEPTION
CREATE OR REPLACE PROCEDURE sell_car(
    p_car_id INTEGER, p_customer_id INTEGER, p_sale_price DOUBLE PRECISION)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status TEXT;
BEGIN
    IF p_sale_price IS NULL OR p_sale_price <= 0 THEN
        RAISE EXCEPTION 'Ціна продажу має бути додатною, отримано %', p_sale_price;
    END IF;

    SELECT status INTO v_status FROM cars WHERE id = p_car_id FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Автомобіля з id % не існує', p_car_id;
    END IF;

    IF v_status IS DISTINCT FROM 'в наявності' THEN
        RAISE EXCEPTION 'Автомобіль % не можна продати, його статус: %', p_car_id, v_status;
    END IF;

    BEGIN
        INSERT INTO sales (car_id, customer_id, sale_date, sale_price)
        VALUES (p_car_id, p_customer_id, CURRENT_DATE, p_sale_price);
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE EXCEPTION 'Клієнта з id % не існує', p_customer_id;
    END;

    UPDATE cars SET status = 'продано' WHERE id = p_car_id;

    RAISE NOTICE 'Автомобіль % продано клієнту % за %', p_car_id, p_customer_id, p_sale_price;
END;
$$;
-- Результат:
--   CREATE PROCEDURE

-- Нове повідомлення
CALL sell_car(15, 99, 990000);
-- Результат:
--   ERROR:  Клієнта з id 99 не існує
--   CONTEXT:  PL/pgSQL function sell_car(integer,integer,double precision) line 24 at RAISE

-- Знову нічого не змінилося
SELECT id, brand, model, price, status FROM cars WHERE id = 15;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id |  brand  | model | price  |   status
--   ----+---------+-------+--------+-------------
--    15 | Peugeot | 3008  | 990000 | в наявності
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

-- =====================================================
-- Завдання 3. Порційна обробка з COMMIT
-- =====================================================

CREATE OR REPLACE PROCEDURE reprice_cars(p_percent NUMERIC, p_max NUMERIC)
LANGUAGE plpgsql
AS $$
DECLARE
    r RECORD;
    v_new NUMERIC;
BEGIN
    FOR r IN SELECT id, price FROM cars ORDER BY id LOOP
        v_new := round(r.price::numeric * (1 + p_percent / 100), 2);
        IF v_new > p_max THEN
            RAISE EXCEPTION 'Ціна автомобіля % перевищила б межу: %', r.id, v_new;
        END IF;
        UPDATE cars SET price = v_new WHERE id = r.id;
        COMMIT;
    END LOOP;
END;
$$;
-- Результат:
--   CREATE PROCEDURE

-- Значення ДО виклику
SELECT id, brand, model, price FROM cars ORDER BY id;
-- Результат:
--    id |     brand     |     model     |  price
--   ----+---------------+---------------+---------
--     1 | Toyota        | Corolla       |  730000
--     2 | Volkswagen    | Golf          |  650000
--     3 | Skoda         | Octavia       |  800000
--     4 | Renault       | Duster        |  580000
--     5 | Hyundai       | Tucson        |  950000
--     6 | Ford          | Focus         |  490000
--     7 | Toyota        | RAV4          | 1150000
--     8 | Skoda         | Kodiaq        | 1050000
--     9 | Volkswagen    | Tiguan        | 1280000
--    10 | Renault       | Megane        |  680000
--    11 | Hyundai       | Elantra       |  820000
--    12 | Kia           | Ceed          |  790000
--    13 | Ford          | Kuga          |  870000
--    14 | Mazda         | 3             |  830000
--    15 | Peugeot       | 3008          |  990000
--    16 | Mitsubishi    | Outlander     |  820000
--    17 | Volvo         | XC60          |    NULL
--    18 | Subaru        | Forester      | 1100000
--    19 | Mercedes-Benz | E 200         |    NULL
--    20 | Nissan        | Qashqai       |  860000
--    21 | Toyota        | Camry         | 1350000
--    22 | Honda         | CR-V          | 1190000
--    23 | BMW           | X3, xDrive20d | 1650000
--    24 | Тест          | Перевірка id  |  100000
--    25 | Mazda         | CX-5          | 1250000
--    26 | Kia           | Sportage      | 1180000
--    28 | Skoda         | Fabia         |  640000
--    29 | Honda         | Civic         |  990000
--   (28 rows)

-- Виконувати окремо
CALL reprice_cars(10, 1300000);
-- Результат:
--   ERROR:  Ціна автомобіля 9 перевищила б межу: 1408000.00
--   CONTEXT:  PL/pgSQL function reprice_cars(numeric,numeric) line 9 at RAISE

-- Значення ПІСЛЯ виклику: змінилися лише id 1-8
SELECT id, brand, model, price FROM cars ORDER BY id;
-- Результат:
--    id |     brand     |     model     |  price
--   ----+---------------+---------------+---------
--     1 | Toyota        | Corolla       |  803000
--     2 | Volkswagen    | Golf          |  715000
--     3 | Skoda         | Octavia       |  880000
--     4 | Renault       | Duster        |  638000
--     5 | Hyundai       | Tucson        | 1045000
--     6 | Ford          | Focus         |  539000
--     7 | Toyota        | RAV4          | 1265000
--     8 | Skoda         | Kodiaq        | 1155000
--     9 | Volkswagen    | Tiguan        | 1280000
--    10 | Renault       | Megane        |  680000
--    11 | Hyundai       | Elantra       |  820000
--    12 | Kia           | Ceed          |  790000
--    13 | Ford          | Kuga          |  870000
--    14 | Mazda         | 3             |  830000
--    15 | Peugeot       | 3008          |  990000
--    16 | Mitsubishi    | Outlander     |  820000
--    17 | Volvo         | XC60          |    NULL
--    18 | Subaru        | Forester      | 1100000
--    19 | Mercedes-Benz | E 200         |    NULL
--    20 | Nissan        | Qashqai       |  860000
--    21 | Toyota        | Camry         | 1350000
--    22 | Honda         | CR-V          | 1190000
--    23 | BMW           | X3, xDrive20d | 1650000
--    24 | Тест          | Перевірка id  |  100000
--    25 | Mazda         | CX-5          | 1250000
--    26 | Kia           | Sportage      | 1180000
--    28 | Skoda         | Fabia         |  640000
--    29 | Honda         | Civic         |  990000
--   (28 rows)

-- =====================================================
-- Завдання 4(а). CALL усередині явної транзакції
-- =====================================================

-- У pgAdmin: спершу BEGIN та CALL, після помилки окремо ROLLBACK
BEGIN;
CALL reprice_cars(10, 10000000);
ROLLBACK;
-- Результат:
--   BEGIN
--   ERROR:  invalid transaction termination
--   CONTEXT:  PL/pgSQL function reprice_cars(numeric,numeric) line 12 at COMMIT
--   ROLLBACK

-- Значення не змінилися
SELECT id, brand, model, price FROM cars ORDER BY id;
-- Результат:
--    id |     brand     |     model     |  price
--   ----+---------------+---------------+---------
--     1 | Toyota        | Corolla       |  803000
--     2 | Volkswagen    | Golf          |  715000
--     3 | Skoda         | Octavia       |  880000
--     4 | Renault       | Duster        |  638000
--     5 | Hyundai       | Tucson        | 1045000
--     6 | Ford          | Focus         |  539000
--     7 | Toyota        | RAV4          | 1265000
--     8 | Skoda         | Kodiaq        | 1155000
--     9 | Volkswagen    | Tiguan        | 1280000
--    10 | Renault       | Megane        |  680000
--    11 | Hyundai       | Elantra       |  820000
--    12 | Kia           | Ceed          |  790000
--    13 | Ford          | Kuga          |  870000
--    14 | Mazda         | 3             |  830000
--    15 | Peugeot       | 3008          |  990000
--    16 | Mitsubishi    | Outlander     |  820000
--    17 | Volvo         | XC60          |    NULL
--    18 | Subaru        | Forester      | 1100000
--    19 | Mercedes-Benz | E 200         |    NULL
--    20 | Nissan        | Qashqai       |  860000
--    21 | Toyota        | Camry         | 1350000
--    22 | Honda         | CR-V          | 1190000
--    23 | BMW           | X3, xDrive20d | 1650000
--    24 | Тест          | Перевірка id  |  100000
--    25 | Mazda         | CX-5          | 1250000
--    26 | Kia           | Sportage      | 1180000
--    28 | Skoda         | Fabia         |  640000
--    29 | Honda         | Civic         |  990000
--   (28 rows)

-- =====================================================
-- Завдання 4(б). COMMIT усередині блоку з EXCEPTION
-- =====================================================

-- Тимчасова (навмисно помилкова) версія
CREATE OR REPLACE PROCEDURE sell_car(
    p_car_id INTEGER, p_customer_id INTEGER, p_sale_price DOUBLE PRECISION)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status TEXT;
BEGIN
    IF p_sale_price IS NULL OR p_sale_price <= 0 THEN
        RAISE EXCEPTION 'Ціна продажу має бути додатною, отримано %', p_sale_price;
    END IF;

    SELECT status INTO v_status FROM cars WHERE id = p_car_id FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Автомобіля з id % не існує', p_car_id;
    END IF;

    IF v_status IS DISTINCT FROM 'в наявності' THEN
        RAISE EXCEPTION 'Автомобіль % не можна продати, його статус: %', p_car_id, v_status;
    END IF;

    BEGIN
        INSERT INTO sales (car_id, customer_id, sale_date, sale_price)
        VALUES (p_car_id, p_customer_id, CURRENT_DATE, p_sale_price);
        COMMIT;
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE EXCEPTION 'Клієнта з id % не існує', p_customer_id;
    END;

    UPDATE cars SET status = 'продано' WHERE id = p_car_id;

    RAISE NOTICE 'Автомобіль % продано клієнту % за %', p_car_id, p_customer_id, p_sale_price;
END;
$$;
-- Результат:
--   CREATE PROCEDURE

-- Стан ДО
SELECT id, brand, model, price, status FROM cars WHERE id = 15;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id |  brand  | model | price  |   status
--   ----+---------+-------+--------+-------------
--    15 | Peugeot | 3008  | 990000 | в наявності
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

CALL sell_car(15, 2, 990000);
-- Результат:
--   ERROR:  cannot commit while a subtransaction is active
--   CONTEXT:  PL/pgSQL function sell_car(integer,integer,double precision) line 22 at COMMIT

-- Нічого не змінилося
SELECT id, brand, model, price, status FROM cars WHERE id = 15;
SELECT COUNT(*) AS sales_count, MAX(id) AS max_sale_id FROM sales;
-- Результат:
--    id |  brand  | model | price  |   status
--   ----+---------+-------+--------+-------------
--    15 | Peugeot | 3008  | 990000 | в наявності
--   (1 row)
--    sales_count | max_sale_id
--   -------------+-------------
--             17 |          18
--   (1 row)

-- Повернення процедури до робочого стану
CREATE OR REPLACE PROCEDURE sell_car(
    p_car_id INTEGER, p_customer_id INTEGER, p_sale_price DOUBLE PRECISION)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status TEXT;
BEGIN
    IF p_sale_price IS NULL OR p_sale_price <= 0 THEN
        RAISE EXCEPTION 'Ціна продажу має бути додатною, отримано %', p_sale_price;
    END IF;

    SELECT status INTO v_status FROM cars WHERE id = p_car_id FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Автомобіля з id % не існує', p_car_id;
    END IF;

    IF v_status IS DISTINCT FROM 'в наявності' THEN
        RAISE EXCEPTION 'Автомобіль % не можна продати, його статус: %', p_car_id, v_status;
    END IF;

    BEGIN
        INSERT INTO sales (car_id, customer_id, sale_date, sale_price)
        VALUES (p_car_id, p_customer_id, CURRENT_DATE, p_sale_price);
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE EXCEPTION 'Клієнта з id % не існує', p_customer_id;
    END;

    UPDATE cars SET status = 'продано' WHERE id = p_car_id;

    RAISE NOTICE 'Автомобіль % продано клієнту % за %', p_car_id, p_customer_id, p_sale_price;
END;
$$;
-- Результат:
--   CREATE PROCEDURE

-- =====================================================
-- Завдання 5 (додаткове). Без COMMIT
-- =====================================================

-- Повертаємо значення, записані перед завданням 3
UPDATE cars SET price = v.price
FROM (VALUES (1, 730000), (2, 650000), (3, 800000), (4, 580000),
             (5, 950000), (6, 490000), (7, 1150000), (8, 1050000)) AS v(id, price)
WHERE cars.id = v.id;
-- Результат:
--   UPDATE 8

CREATE OR REPLACE PROCEDURE reprice_cars(p_percent NUMERIC, p_max NUMERIC)
LANGUAGE plpgsql
AS $$
DECLARE
    r RECORD;
    v_new NUMERIC;
BEGIN
    FOR r IN SELECT id, price FROM cars ORDER BY id LOOP
        v_new := round(r.price::numeric * (1 + p_percent / 100), 2);
        IF v_new > p_max THEN
            RAISE EXCEPTION 'Ціна автомобіля % перевищила б межу: %', r.id, v_new;
        END IF;
        UPDATE cars SET price = v_new WHERE id = r.id;
    END LOOP;
END;
$$;
-- Результат:
--   CREATE PROCEDURE

-- Значення ДО виклику
SELECT id, brand, model, price FROM cars ORDER BY id;
-- Результат:
--    id |     brand     |     model     |  price
--   ----+---------------+---------------+---------
--     1 | Toyota        | Corolla       |  730000
--     2 | Volkswagen    | Golf          |  650000
--     3 | Skoda         | Octavia       |  800000
--     4 | Renault       | Duster        |  580000
--     5 | Hyundai       | Tucson        |  950000
--     6 | Ford          | Focus         |  490000
--     7 | Toyota        | RAV4          | 1150000
--     8 | Skoda         | Kodiaq        | 1050000
--     9 | Volkswagen    | Tiguan        | 1280000
--    10 | Renault       | Megane        |  680000
--    11 | Hyundai       | Elantra       |  820000
--    12 | Kia           | Ceed          |  790000
--    13 | Ford          | Kuga          |  870000
--    14 | Mazda         | 3             |  830000
--    15 | Peugeot       | 3008          |  990000
--    16 | Mitsubishi    | Outlander     |  820000
--    17 | Volvo         | XC60          |    NULL
--    18 | Subaru        | Forester      | 1100000
--    19 | Mercedes-Benz | E 200         |    NULL
--    20 | Nissan        | Qashqai       |  860000
--    21 | Toyota        | Camry         | 1350000
--    22 | Honda         | CR-V          | 1190000
--    23 | BMW           | X3, xDrive20d | 1650000
--    24 | Тест          | Перевірка id  |  100000
--    25 | Mazda         | CX-5          | 1250000
--    26 | Kia           | Sportage      | 1180000
--    28 | Skoda         | Fabia         |  640000
--    29 | Honda         | Civic         |  990000
--   (28 rows)

-- Ті самі параметри, що в завданні 3
CALL reprice_cars(10, 1300000);
-- Результат:
--   ERROR:  Ціна автомобіля 9 перевищила б межу: 1408000.00
--   CONTEXT:  PL/pgSQL function reprice_cars(numeric,numeric) line 9 at RAISE

-- Жоден рядок не змінився
SELECT id, brand, model, price FROM cars ORDER BY id;
-- Результат:
--    id |     brand     |     model     |  price
--   ----+---------------+---------------+---------
--     1 | Toyota        | Corolla       |  730000
--     2 | Volkswagen    | Golf          |  650000
--     3 | Skoda         | Octavia       |  800000
--     4 | Renault       | Duster        |  580000
--     5 | Hyundai       | Tucson        |  950000
--     6 | Ford          | Focus         |  490000
--     7 | Toyota        | RAV4          | 1150000
--     8 | Skoda         | Kodiaq        | 1050000
--     9 | Volkswagen    | Tiguan        | 1280000
--    10 | Renault       | Megane        |  680000
--    11 | Hyundai       | Elantra       |  820000
--    12 | Kia           | Ceed          |  790000
--    13 | Ford          | Kuga          |  870000
--    14 | Mazda         | 3             |  830000
--    15 | Peugeot       | 3008          |  990000
--    16 | Mitsubishi    | Outlander     |  820000
--    17 | Volvo         | XC60          |    NULL
--    18 | Subaru        | Forester      | 1100000
--    19 | Mercedes-Benz | E 200         |    NULL
--    20 | Nissan        | Qashqai       |  860000
--    21 | Toyota        | Camry         | 1350000
--    22 | Honda         | CR-V          | 1190000
--    23 | BMW           | X3, xDrive20d | 1650000
--    24 | Тест          | Перевірка id  |  100000
--    25 | Mazda         | CX-5          | 1250000
--    26 | Kia           | Sportage      | 1180000
--    28 | Skoda         | Fabia         |  640000
--    29 | Honda         | Civic         |  990000
--   (28 rows)
