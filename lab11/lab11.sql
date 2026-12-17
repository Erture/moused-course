-- Практическая работа № 11. Вариант 1 (SP)
-- ФИО: __________  Группа: __________
BEGIN;
DROP MATERIALIZED VIEW IF EXISTS lab.mv_monthly_state_sales;
DROP VIEW IF EXISTS lab.v_order_summary;
DROP TABLE IF EXISTS lab.geo_tree;
-- Одна строка на заказ, включая заказы без позиций.
CREATE VIEW lab.v_order_summary AS
SELECT o.order_id, c.customer_state, o.order_purchase_timestamp,
    COUNT(i.order_item_id) AS items_count,
    COALESCE(SUM(i.price + i.freight_value), 0) AS total_amount
FROM olist.orders o
JOIN olist.customers c USING (customer_id)
LEFT JOIN olist.order_items i USING (order_id)
GROUP BY o.order_id, c.customer_state, o.order_purchase_timestamp;
CREATE MATERIALIZED VIEW lab.mv_monthly_state_sales AS
SELECT DATE_TRUNC('month', order_purchase_timestamp) AS month,
    customer_state, COUNT(*) AS orders_count, SUM(total_amount) AS total_amount
FROM lab.v_order_summary
GROUP BY 1, 2;
REFRESH MATERIALIZED VIEW lab.mv_monthly_state_sales;
SELECT * FROM lab.v_order_summary ORDER BY order_id;
SELECT * FROM lab.mv_monthly_state_sales ORDER BY month, customer_state;
-- Аналитика: доля штата в сумме заказов за месяц.
WITH monthly AS (
    SELECT * FROM lab.mv_monthly_state_sales
), totals AS (
    SELECT month, SUM(total_amount) AS month_total FROM monthly GROUP BY month
), shares AS (
    SELECT m.*, ROUND(100 * m.total_amount / NULLIF(t.month_total, 0), 2) AS pct
    FROM monthly m JOIN totals t USING (month)
)
SELECT * FROM shares ORDER BY month, pct DESC;
-- Географическое дерево BR → штат → город.
CREATE TABLE lab.geo_tree (
    node_id text PRIMARY KEY,
    parent_id text REFERENCES lab.geo_tree(node_id),
    node_type text NOT NULL CHECK (node_type IN ('country','state','city')),
    node_name text NOT NULL
);
INSERT INTO lab.geo_tree VALUES ('BR', NULL, 'country', 'Brazil');
INSERT INTO lab.geo_tree
SELECT 'ST:' || customer_state, 'BR', 'state', customer_state
FROM olist.customers WHERE customer_state IS NOT NULL GROUP BY customer_state;
WITH ranked AS (
    SELECT customer_state, customer_city,
        ROW_NUMBER() OVER (
            PARTITION BY customer_state ORDER BY COUNT(*) DESC, customer_city
        ) AS rn
    FROM olist.customers
    WHERE customer_state IS NOT NULL AND customer_city IS NOT NULL
    GROUP BY customer_state, customer_city
)
INSERT INTO lab.geo_tree
SELECT 'CT:' || customer_state || ':' || customer_city,
    'ST:' || customer_state, 'city', customer_city
FROM ranked WHERE rn <= 20;
-- Прямой обход поддерева SP.
WITH RECURSIVE tree AS (
    SELECT 0 AS depth, node_id, node_name, ARRAY[node_id] AS path
    FROM lab.geo_tree WHERE node_id = 'ST:SP'
    UNION ALL
    SELECT t.depth + 1, g.node_id, g.node_name, t.path || g.node_id
    FROM tree t JOIN lab.geo_tree g ON g.parent_id = t.node_id
    WHERE NOT g.node_id = ANY(t.path)
)
SELECT depth, node_id, ARRAY_TO_STRING(path, ' / ') AS path, node_name
FROM tree ORDER BY depth, node_id;
-- Обратный обход от первого по алфавиту города SP до BR.
WITH RECURSIVE chosen AS (
    SELECT * FROM lab.geo_tree WHERE parent_id = 'ST:SP'
    ORDER BY node_name LIMIT 1
), ancestors AS (
    SELECT 0 AS depth, node_id, parent_id, node_name, ARRAY[node_id] AS path
    FROM chosen
    UNION ALL
    SELECT a.depth + 1, g.node_id, g.parent_id, g.node_name, a.path || g.node_id
    FROM ancestors a JOIN lab.geo_tree g ON g.node_id = a.parent_id
    WHERE NOT g.node_id = ANY(a.path)
)
SELECT depth, node_id, ARRAY_TO_STRING(path, ' / ') AS path, node_name
FROM ancestors ORDER BY depth;
-- Количество потомков каждого штата (без самого штата).
WITH RECURSIVE descendants AS (
    SELECT node_id AS root_id, node_id, ARRAY[node_id] AS path
    FROM lab.geo_tree WHERE node_type = 'state'
    UNION ALL
    SELECT d.root_id, g.node_id, d.path || g.node_id
    FROM descendants d JOIN lab.geo_tree g ON g.parent_id = d.node_id
    WHERE NOT g.node_id = ANY(d.path)
)
SELECT root_id, COUNT(*) - 1 AS descendants_count
FROM descendants GROUP BY root_id ORDER BY root_id;
COMMIT;
