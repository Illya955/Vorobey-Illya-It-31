-- Практична робота №18. Згенеровані стовпці у SQLite
-- Варіант 3


-- =====================================================
-- Завдання 1. Похідне числове значення: ціна зі знижкою 5%
-- =====================================================

ALTER TABLE cars ADD COLUMN price_with_discount REAL
    GENERATED ALWAYS AS (ROUND(price * 0.95, 2)) VIRTUAL;
-- Результат: виконано успішно

SELECT id, brand, model, price, price_with_discount
FROM cars
ORDER BY id;
-- Результат:
--   id | brand         | model         | price     | price_with_discount
--   ---+---------------+---------------+-----------+--------------------
--   1  | Toyota        | Corolla       | 730000.0  | 693500.0
--   2  | Volkswagen    | Golf          | 650000.0  | 617500.0
--   3  | Skoda         | Octavia       | 780000.0  | 741000.0
--   4  | Renault       | Duster        | 580000.0  | 551000.0
--   5  | Hyundai       | Tucson        | 950000.0  | 902500.0
--   6  | Ford          | Focus         | 490000.0  | 465500.0
--   7  | Toyota        | RAV4          | 1150000.0 | 1092500.0
--   8  | Skoda         | Kodiaq        | 1050000.0 | 997500.0
--   9  | Volkswagen    | Tiguan        | 1280000.0 | 1216000.0
--   10 | Renault       | Megane        | 680000.0  | 646000.0
--   11 | Hyundai       | Elantra       | 820000.0  | 779000.0
--   12 | Kia           | Ceed          | 790000.0  | 750500.0
--   13 | Ford          | Kuga          | 870000.0  | 826500.0
--   14 | Mazda         | 3             | 830000.0  | 788500.0
--   15 | Peugeot       | 3008          | 990000.0  | 940500.0
--   16 | Mitsubishi    | Outlander     | 820000.0  | 779000.0
--   17 | Volvo         | XC60          | NULL      | NULL
--   18 | Subaru        | Forester      | 1100000.0 | 1045000.0
--   19 | Mercedes-Benz | E 200         | NULL      | NULL
--   20 | Nissan        | Qashqai       | 860000.0  | 817000.0
--   21 | Toyota        | Camry         | 1350000.0 | 1282500.0
--   22 | Honda         | CR-V          | 1190000.0 | 1130500.0
--   23 | BMW           | X3, xDrive20d | 1650000.0 | 1567500.0
-- (рядків: 23)

-- =====================================================
-- Завдання 2. Логічний прапорець: чи продано автомобіль
-- =====================================================

ALTER TABLE cars ADD COLUMN is_sold INTEGER
    GENERATED ALWAYS AS (status = 'продано') VIRTUAL;
-- Результат: виконано успішно

SELECT id, brand, model, status, is_sold
FROM cars
ORDER BY id;
-- Результат:
--   id | brand         | model         | status        | is_sold
--   ---+---------------+---------------+---------------+--------
--   1  | Toyota        | Corolla       | продано       | 1
--   2  | Volkswagen    | Golf          | продано       | 1
--   3  | Skoda         | Octavia       | в наявності   | 0
--   4  | Renault       | Duster        | тестова зміна | 0
--   5  | Hyundai       | Tucson        | тестова зміна | 0
--   6  | Ford          | Focus         | тестова зміна | 0
--   7  | Toyota        | RAV4          | в наявності   | 0
--   8  | Skoda         | Kodiaq        | в наявності   | 0
--   9  | Volkswagen    | Tiguan        | продано       | 1
--   10 | Renault       | Megane        | в наявності   | 0
--   11 | Hyundai       | Elantra       | продано       | 1
--   12 | Kia           | Ceed          | в наявності   | 0
--   13 | Ford          | Kuga          | в наявності   | 0
--   14 | Mazda         | 3             | продано       | 1
--   15 | Peugeot       | 3008          | в наявності   | 0
--   16 | Mitsubishi    | Outlander     | продано       | 1
--   17 | Volvo         | XC60          | в наявності   | 0
--   18 | Subaru        | Forester      | в наявності   | 0
--   19 | Mercedes-Benz | E 200         | зарезервовано | 0
--   20 | Nissan        | Qashqai       | продано       | 1
--   21 | Toyota        | Camry         | в наявності   | 0
--   22 | Honda         | CR-V          | в наявності   | 0
--   23 | BMW           | X3, xDrive20d | в наявності   | 0
-- (рядків: 23)

-- Перевірка: 1 лише для статусу 'продано'
SELECT status, is_sold, COUNT(*) AS cars_count
FROM cars
GROUP BY status, is_sold
ORDER BY status;
-- Результат:
--   status        | is_sold | cars_count
--   --------------+---------+-----------
--   в наявності   | 0       | 12
--   зарезервовано | 0       | 1
--   продано       | 1       | 7
--   тестова зміна | 0       | 3
-- (рядків: 4)

-- У cars.status діє NOT NULL, тому поведінку з NULL показано окремим виразом
SELECT NULL = 'продано' AS flag_for_null;
-- Результат:
--   flag_for_null
--   -------------
--   NULL
-- (рядків: 1)

-- =====================================================
-- Завдання 3. Свідома помилка прямого запису
-- =====================================================

UPDATE cars SET price_with_discount = 1 WHERE id = 3;
-- ПОМИЛКА: cannot UPDATE generated column "price_with_discount"

-- =====================================================
-- Завдання 4. Автоматичний перерахунок
-- =====================================================

-- ДО зміни
SELECT id, brand, model, price, price_with_discount
FROM cars
WHERE id = 3;
-- Результат:
--   id | brand | model   | price    | price_with_discount
--   ---+-------+---------+----------+--------------------
--   3  | Skoda | Octavia | 780000.0 | 741000.0
-- (рядків: 1)

-- Змінюється лише базова колонка
UPDATE cars SET price = 800000 WHERE id = 3;
-- Результат: виконано успішно, змінено рядків: 1

-- ПІСЛЯ зміни
SELECT id, brand, model, price, price_with_discount
FROM cars
WHERE id = 3;
-- Результат:
--   id | brand | model   | price    | price_with_discount
--   ---+-------+---------+----------+--------------------
--   3  | Skoda | Octavia | 800000.0 | 760000.0
-- (рядків: 1)

-- =====================================================
-- Завдання 5. WHERE за згенерованим стовпцем
-- =====================================================

-- Непродані автомобілі, які навіть зі знижкою коштують понад 900 000
SELECT brand, model, price, price_with_discount, status
FROM cars
WHERE price_with_discount > 900000 AND is_sold = 0
ORDER BY price_with_discount;
-- Результат:
--   brand   | model         | price     | price_with_discount | status
--   --------+---------------+-----------+---------------------+--------------
--   Hyundai | Tucson        | 950000.0  | 902500              | тестова зміна
--   Peugeot | 3008          | 990000.0  | 940500              | в наявності
--   Skoda   | Kodiaq        | 1050000.0 | 997500              | в наявності
--   Subaru  | Forester      | 1100000.0 | 1045000             | в наявності
--   Toyota  | RAV4          | 1150000.0 | 1092500             | в наявності
--   Honda   | CR-V          | 1190000.0 | 1130500             | в наявності
--   Toyota  | Camry         | 1350000.0 | 1282500             | в наявності
--   BMW     | X3, xDrive20d | 1650000.0 | 1567500             | в наявності
-- (рядків: 8)
