-- Практическая работа № 7
-- ФИО: ____________________
-- Группа: ____________________
-- Вариант: 1
-- Работа общая, без вариантов.
-- Число NULL во всех необязательных столбцах.
SELECT
'orders' AS table_name,
v.column_name,
count(*) FILTER (WHERE v.is_null) AS null_count
FROM olist.orders t
CROSS JOIN LATERAL (
    VALUES ('order_status', t.order_status IS NULL),
    ('order_purchase_timestamp', t.order_purchase_timestamp IS NULL),
    ('order_approved_at', t.order_approved_at IS NULL),
    ('order_delivered_carrier_date', t.order_delivered_carrier_date IS NULL),
    ('order_delivered_customer_date', t.order_delivered_customer_date IS NULL),
    ('order_estimated_delivery_date', t.order_estimated_delivery_date IS NULL)
) v(column_name, is_null)
GROUP BY v.column_name
UNION ALL
SELECT
'products' AS table_name,
v.column_name,
count(*) FILTER (WHERE v.is_null) AS null_count
FROM olist.products t
CROSS JOIN LATERAL (
    VALUES ('product_category_name', t.product_category_name IS NULL),
    ('product_name_lenght', t.product_name_lenght IS NULL),
    ('product_description_lenght', t.product_description_lenght IS NULL),
    ('product_photos_qty', t.product_photos_qty IS NULL),
    ('product_weight_g', t.product_weight_g IS NULL),
    ('product_length_cm', t.product_length_cm IS NULL),
    ('product_height_cm', t.product_height_cm IS NULL),
    ('product_width_cm', t.product_width_cm IS NULL)
) v(column_name, is_null)
GROUP BY v.column_name
UNION ALL
SELECT
'order_reviews' AS table_name,
v.column_name,
count(*) FILTER (WHERE v.is_null) AS null_count
FROM olist.order_reviews t
CROSS JOIN LATERAL (
    VALUES ('review_score', t.review_score IS NULL),
    ('review_comment_title', t.review_comment_title IS NULL),
    ('review_comment_message', t.review_comment_message IS NULL),
    ('review_creation_date', t.review_creation_date IS NULL),
    ('review_answer_timestamp', t.review_answer_timestamp IS NULL)
) v(column_name, is_null)
GROUP BY v.column_name
ORDER BY table_name,
column_name;

-- COUNT(*) учитывает все строки, COUNT(column) исключает NULL.
SELECT
count(*) AS all_orders,
count(order_delivered_customer_date) AS dated_orders
FROM olist.orders;

-- Ошибочные сравнения и корректные предикаты.
SELECT
count(*) FILTER (WHERE order_delivered_customer_date = NULL) AS wrong_equal,
count(*) FILTER (WHERE order_delivered_customer_date <> NULL) AS wrong_not_equal,
count(*) FILTER (WHERE order_delivered_customer_date IS NULL) AS missing,
count(*) FILTER (WHERE order_delivered_customer_date IS NOT NULL) AS present
FROM olist.orders;

-- NULL-безопасное сравнение.
SELECT
NULL::text IS DISTINCT FROM 'x' AS different,
NULL::text IS DISTINCT FROM NULL::text AS both_null;

-- NOT IN с NULL даёт UNKNOWN для несовпадающих значений; NOT EXISTS сохраняет их.
BEGIN;

CREATE TEMP TABLE temp_ids(id text)
ON COMMIT DROP;

INSERT INTO temp_ids
SELECT
order_id
FROM olist.orders
ORDER BY order_id
LIMIT 1;

INSERT INTO temp_ids
VALUES (NULL);

SELECT
count(*) FILTER (WHERE o.order_id NOT IN (
    SELECT
    id
    FROM temp_ids
)) AS not_in_count,
count(*) FILTER (WHERE NOT EXISTS (
    SELECT
    1
    FROM temp_ids t
    WHERE t.id = o.order_id
)) AS not_exists_count
FROM olist.orders o;

COMMIT;

-- ON сохраняет все заказы, WHERE исключает заказы без подходящего отзыва.
SELECT
count(DISTINCT o.order_id) AS orders_on
FROM olist.orders o
LEFT JOIN olist.order_reviews r
ON r.order_id = o.order_id
AND r.review_score >= 4;

SELECT
count(DISTINCT o.order_id) AS orders_where
FROM olist.orders o
LEFT JOIN olist.order_reviews r
ON r.order_id = o.order_id
WHERE r.review_score >= 4;

-- COALESCE заменяет отсутствующий комментарий, NULLIF защищает от деления на ноль.
SELECT
review_id,
coalesce(review_comment_message, 'Нет комментария') AS comment_text
FROM olist.order_reviews;

SELECT
10.0 / NULLIF(0, 0) AS safe_division;

-- Профиль качества: доли в процентах.
SELECT
'orders_without_delivery_date' AS metric,
round(100.0 * count(*) FILTER (WHERE order_delivered_customer_date IS NULL) / NULLIF(count(*),
    0), 2) AS percent
FROM olist.orders
UNION ALL
SELECT
'products_without_category',
round(100.0 * count(*) FILTER (WHERE product_category_name IS NULL) / NULLIF(count(*), 0), 2)
FROM olist.products
UNION ALL
SELECT
'reviews_without_text',
round(100.0 * count(*) FILTER (WHERE review_comment_message IS NULL) / NULLIF(count(*), 0), 2)
FROM olist.order_reviews;

-- NULL в review_comment_message естественен: текст необязателен.
-- NULL в product_category_name может указывать на неполноту классификации товара.
