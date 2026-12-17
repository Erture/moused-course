-- Практическая работа № 2. Множества и мультимножества в SQL
-- PostgreSQL. База данных olist, схема olist.
-- Укажите номер своего варианта (1–10) в INSERT.
CREATE TEMP TABLE lab02_variant (n integer CHECK (n BETWEEN 1 AND 10));
INSERT INTO lab02_variant VALUES (1);
CREATE TEMP VIEW lab02_states AS
SELECT x, y FROM (VALUES (1,'SP','RJ'),(2,'MG','PR'),(3,'RS','SC'),
(4,'BA','PE'),(5,'GO','DF'),(6,'ES','RJ'),(7,'CE','PE'),
(8,'MT','MS'),(9,'PA','AM'),(10,'MA','PI')) AS v(n,x,y)
JOIN lab02_variant USING (n);

CREATE TEMP VIEW lab02_purchases AS
SELECT c.customer_state, i.product_id
FROM olist.customers c
JOIN olist.orders o ON o.customer_id = c.customer_id
JOIN olist.order_items i ON i.order_id = o.order_id
WHERE o.order_status = 'delivered';

-- 1. Исходные запросы A и B сохраняют повторные покупки.
CREATE TEMP VIEW lab02_a AS SELECT product_id FROM lab02_purchases
WHERE customer_state = (SELECT x FROM lab02_states);
CREATE TEMP VIEW lab02_b AS SELECT product_id FROM lab02_purchases
WHERE customer_state = (SELECT y FROM lab02_states);
SELECT * FROM lab02_a ORDER BY product_id;
SELECT * FROM lab02_b ORDER BY product_id;
SELECT 'A' AS set_name, count(*) AS rows_count, count(DISTINCT product_id) AS distinct_count FROM lab02_a
UNION ALL
SELECT 'B', count(*), count(DISTINCT product_id) FROM lab02_b;

-- 2. UNION удаляет дубликаты; UNION ALL сохраняет все строки.
CREATE TEMP VIEW lab02_union AS SELECT * FROM lab02_a UNION SELECT * FROM lab02_b;
CREATE TEMP VIEW lab02_union_all AS SELECT * FROM lab02_a UNION ALL SELECT * FROM lab02_b;
SELECT * FROM lab02_union ORDER BY product_id;
SELECT * FROM lab02_union_all ORDER BY product_id;
SELECT (SELECT count(*) FROM lab02_union) AS union_count,
       (SELECT count(*) FROM lab02_union_all) AS union_all_count,
       (SELECT count(*) FROM lab02_union_all)-(SELECT count(*) FROM lab02_union) AS extra_rows;

-- 3. Пересечение.
CREATE TEMP VIEW lab02_intersection AS SELECT * FROM lab02_a INTERSECT SELECT * FROM lab02_b;
SELECT * FROM lab02_intersection ORDER BY product_id;

-- 4. Разности.
CREATE TEMP VIEW lab02_ab AS SELECT * FROM lab02_a EXCEPT SELECT * FROM lab02_b;
CREATE TEMP VIEW lab02_ba AS SELECT * FROM lab02_b EXCEPT SELECT * FROM lab02_a;
SELECT * FROM lab02_ab ORDER BY product_id;
SELECT * FROM lab02_ba ORDER BY product_id;

-- 5. Проверка коммутативности: обе симметрические разности должны быть пустыми.
WITH reverse_union AS (SELECT * FROM lab02_b UNION SELECT * FROM lab02_a),
reverse_intersection AS (SELECT * FROM lab02_b INTERSECT SELECT * FROM lab02_a)
SELECT NOT EXISTS (SELECT * FROM lab02_union EXCEPT SELECT * FROM reverse_union)
AND NOT EXISTS (SELECT * FROM reverse_union EXCEPT SELECT * FROM lab02_union) AS union_commutative,
NOT EXISTS (SELECT * FROM lab02_intersection EXCEPT SELECT * FROM reverse_intersection)
AND NOT EXISTS (SELECT * FROM reverse_intersection EXCEPT SELECT * FROM lab02_intersection) AS intersection_commutative;

-- 6. Разность в общем случае некоммутативна. На данных проверяем неравенство результатов.
SELECT EXISTS (SELECT * FROM lab02_ab EXCEPT SELECT * FROM lab02_ba)
OR EXISTS (SELECT * FROM lab02_ba EXCEPT SELECT * FROM lab02_ab) AS difference_not_commutative_on_data;

-- 7. Пересечение через EXISTS. DISTINCT устраняет повторения из A.
CREATE TEMP VIEW lab02_exists AS
SELECT DISTINCT a.product_id FROM lab02_a a
WHERE EXISTS (SELECT 1 FROM lab02_b b WHERE b.product_id IS NOT DISTINCT FROM a.product_id);
SELECT * FROM lab02_exists ORDER BY product_id;

-- 8. Намеренно убираем DISTINCT: повторные покупки остаются.
SELECT a.product_id FROM lab02_a a
WHERE EXISTS (SELECT 1 FROM lab02_b b WHERE b.product_id IS NOT DISTINCT FROM a.product_id)
ORDER BY a.product_id;
SELECT a.product_id, count(*) AS occurrences FROM lab02_a a
WHERE EXISTS (SELECT 1 FROM lab02_b b WHERE b.product_id IS NOT DISTINCT FROM a.product_id)
GROUP BY a.product_id HAVING count(*) > 1 ORDER BY occurrences DESC, a.product_id;

-- 9. UNION, INTERSECT, EXCEPT и SELECT DISTINCT возвращают множества.
-- SELECT без DISTINCT, UNION ALL, INTERSECT ALL и EXCEPT ALL могут вернуть мультимножества.
-- ORDER BY задаёт порядок вывода, но не изменяет принадлежность элементов множеству.

-- Итоговая таблица для README.
SELECT 'A' AS operation, count(DISTINCT product_id) AS cardinality FROM lab02_a
UNION ALL SELECT 'B', count(DISTINCT product_id) FROM lab02_b
UNION ALL SELECT 'A union B', count(*) FROM lab02_union
UNION ALL SELECT 'A intersection B', count(*) FROM lab02_intersection
UNION ALL SELECT 'A minus B', count(*) FROM lab02_ab
UNION ALL SELECT 'B minus A', count(*) FROM lab02_ba;

-- Очистка временных объектов для повторного запуска.
DROP VIEW lab02_exists, lab02_ab, lab02_ba, lab02_intersection, lab02_union_all, lab02_union;
DROP VIEW lab02_a, lab02_b;
DROP VIEW lab02_purchases, lab02_states;
DROP TABLE lab02_variant;