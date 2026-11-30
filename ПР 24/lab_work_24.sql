-- Практична робота №24. Реалізація тригерів
-- Варіант 5. База даних: autosalon_db


-- =====================================================
-- Завдання 1. Таблиця журналу
-- =====================================================

CREATE TABLE car_log (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    car_id INTEGER,
    action TEXT,
    old_status TEXT,
    new_status TEXT,
    old_price DOUBLE PRECISION,
    new_price DOUBLE PRECISION,
    logged_at TIMESTAMP DEFAULT now()
);
-- Результат:
--   CREATE TABLE

-- =====================================================
-- Завдання 2. AFTER-тригер для журналу змін
-- =====================================================

CREATE OR REPLACE FUNCTION log_car_change() RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO car_log (car_id, action, old_status, new_status, old_price, new_price)
        VALUES (NEW.id, TG_OP, NULL, NEW.status, NULL, NEW.price);
    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.status IS DISTINCT FROM NEW.status
           OR OLD.price IS DISTINCT FROM NEW.price THEN
            INSERT INTO car_log (car_id, action, old_status, new_status, old_price, new_price)
            VALUES (NEW.id, TG_OP, OLD.status, NEW.status, OLD.price, NEW.price);
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

CREATE TRIGGER trg_log_car
AFTER INSERT OR UPDATE ON cars
FOR EACH ROW
EXECUTE FUNCTION log_car_change();
-- Результат:
--   CREATE TRIGGER

INSERT INTO cars (brand, model, year, price)
VALUES ('Toyota', 'Yaris', 2024, 720000);
-- Результат:
--   INSERT 0 1

UPDATE cars SET status = 'зарезервовано'
WHERE brand = 'Toyota' AND model = 'Yaris';
-- Результат:
--   UPDATE 1

-- Записи з'явилися автоматично
SELECT * FROM car_log ORDER BY id;
-- Результат:
--    id | car_id | action | old_status  |  new_status   | old_price | new_price |         logged_at
--   ----+--------+--------+-------------+---------------+-----------+-----------+----------------------------
--     1 |     31 | INSERT | NULL        | в наявності   |      NULL |    720000 | 2026-11-30 12:15:57.413521
--     2 |     31 | UPDATE | в наявності | зарезервовано |    720000 |    720000 | 2026-11-30 12:15:57.446259
--   (2 rows)

-- =====================================================
-- Завдання 3. BEFORE-тригер для перевірки
-- =====================================================

CREATE OR REPLACE FUNCTION check_car_price() RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'продано' AND NEW.price IS NULL THEN
        RAISE EXCEPTION 'Не можна продати автомобіль без ціни (% %)', NEW.brand, NEW.model;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF NEW.price < OLD.price * 0.8 THEN
            RAISE EXCEPTION 'Ціну автомобіля % не можна знизити більш ніж на 20%%: було %, нова %',
                OLD.id, OLD.price, NEW.price;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-- Результат:
--   CREATE FUNCTION

CREATE TRIGGER trg_check_car_price
BEFORE INSERT OR UPDATE ON cars
FOR EACH ROW
EXECUTE FUNCTION check_car_price();
-- Результат:
--   CREATE TRIGGER

-- =====================================================
-- Завдання 4. Перевірка блокування
-- =====================================================

-- ДО спроби
SELECT id, brand, model, price, status FROM cars WHERE id = 18;
-- Результат:
--    id | brand  |  model   |  price  |   status
--   ----+--------+----------+---------+-------------
--    18 | Subaru | Forester | 1100000 | в наявності
--   (1 row)

-- Зниження на 50%
UPDATE cars SET price = 550000 WHERE id = 18;
-- Результат:
--   ERROR:  Ціну автомобіля 18 не можна знизити більш ніж на 20%: було 1100000, нова 550000
--   CONTEXT:  PL/pgSQL function check_car_price() line 9 at RAISE

-- Рядок не змінився
SELECT id, brand, model, price, status FROM cars WHERE id = 18;
-- Результат:
--    id | brand  |  model   |  price  |   status
--   ----+--------+----------+---------+-------------
--    18 | Subaru | Forester | 1100000 | в наявності
--   (1 row)

-- Проданий автомобіль без ціни
INSERT INTO cars (brand, model, year, status)
VALUES ('Audi', 'A4', 2024, 'продано');
-- Результат:
--   ERROR:  Не можна продати автомобіль без ціни (Audi A4)
--   CONTEXT:  PL/pgSQL function check_car_price() line 4 at RAISE

-- Рядок не потрапив у таблицю
SELECT COUNT(*) FROM cars WHERE brand = 'Audi';
-- Результат:
--    count
--   -------
--        0
--   (1 row)

-- =====================================================
-- Завдання 5. Підсумкова перевірка обох тригерів разом
-- =====================================================

-- Журнал для id = 18 ДО перевірки
SELECT * FROM car_log WHERE car_id = 18 ORDER BY id;
-- Результат:
--    id | car_id | action | old_status | new_status | old_price | new_price | logged_at
--   ----+--------+--------+------------+------------+-----------+-----------+-----------
--   (0 rows)

-- Успішна зміна: зниження на 5%
UPDATE cars SET price = 1045000 WHERE id = 18;
-- Результат:
--   UPDATE 1

-- Неуспішна спроба: зниження більш ніж на 20%
UPDATE cars SET price = 500000 WHERE id = 18;
-- Результат:
--   ERROR:  Ціну автомобіля 18 не можна знизити більш ніж на 20%: було 1045000, нова 500000
--   CONTEXT:  PL/pgSQL function check_car_price() line 9 at RAISE

-- Залишилася ціна після успішної зміни
SELECT id, brand, model, price, status FROM cars WHERE id = 18;
-- Результат:
--    id | brand  |  model   |  price  |   status
--   ----+--------+----------+---------+-------------
--    18 | Subaru | Forester | 1045000 | в наявності
--   (1 row)

-- У журналі лише успішна зміна
SELECT * FROM car_log WHERE car_id = 18 ORDER BY id;
-- Результат:
--    id | car_id | action | old_status  | new_status  | old_price | new_price |         logged_at
--   ----+--------+--------+-------------+-------------+-----------+-----------+----------------------------
--     3 |     18 | UPDATE | в наявності | в наявності |   1100000 |   1045000 | 2026-11-30 12:15:57.795014
--   (1 row)
