-- Практическая работа № 3
-- ФИО: ____________________
-- Группа: ____________________
-- Вариант: 1
-- Исходное отношение orders; выборка σ, проекция π, переименование ρ (AS).
-- Исходный запрос.
SELECT
order_id,
customer_id,
order_purchase_timestamp
FROM olist.orders
WHERE order_status = 'delivered'
AND order_purchase_timestamp >= TIMESTAMP '2018-01-01'
AND order_purchase_timestamp < TIMESTAMP '2018-04-01';

-- Две последовательные выборки.
SELECT
order_id,
customer_id,
order_purchase_timestamp
FROM (
    SELECT
    *
    FROM olist.orders
    WHERE order_status = 'delivered'
) AS delivered
WHERE order_purchase_timestamp >= TIMESTAMP '2018-01-01'
AND order_purchase_timestamp < TIMESTAMP '2018-04-01';

-- Ранняя проекция: оставляем также атрибут фильтра.
SELECT
order_id,
customer_id,
order_purchase_timestamp
FROM (
    SELECT
    order_id,
    customer_id,
    order_purchase_timestamp,
    order_status
    FROM olist.orders
) AS projected
WHERE order_status = 'delivered'
AND order_purchase_timestamp >= TIMESTAMP '2018-01-01'
AND order_purchase_timestamp < TIMESTAMP '2018-04-01';

-- Проверка эквивалентности обоих преобразований в обе стороны.
WITH a AS (
    SELECT
    order_id,
    customer_id,
    order_purchase_timestamp
    FROM olist.orders
    WHERE order_status = 'delivered'
    AND order_purchase_timestamp >= TIMESTAMP '2018-01-01'
    AND order_purchase_timestamp < TIMESTAMP '2018-04-01'
),
b AS (
    SELECT
    order_id,
    customer_id,
    order_purchase_timestamp
    FROM (
        SELECT
        *
        FROM olist.orders
        WHERE order_status = 'delivered'
    ) AS delivered
    WHERE order_purchase_timestamp >= TIMESTAMP '2018-01-01'
    AND order_purchase_timestamp < TIMESTAMP '2018-04-01'
),
c AS (
    SELECT
    order_id,
    customer_id,
    order_purchase_timestamp
    FROM (
        SELECT
        order_id,
        customer_id,
        order_purchase_timestamp,
        order_status
        FROM olist.orders
    ) AS projected
    WHERE order_status = 'delivered'
    AND order_purchase_timestamp >= TIMESTAMP '2018-01-01'
    AND order_purchase_timestamp < TIMESTAMP '2018-04-01'
)
SELECT
NOT EXISTS (
    (
        SELECT
        *
        FROM a
        EXCEPT ALL
        SELECT
        *
        FROM b
    )
    UNION ALL (
        SELECT
        *
        FROM b
        EXCEPT ALL
        SELECT
        *
        FROM a
    )
) AS filters_equivalent,
NOT EXISTS (
    (
        SELECT
        *
        FROM a
        EXCEPT ALL
        SELECT
        *
        FROM c
    )
    UNION ALL (
        SELECT
        *
        FROM c
        EXCEPT ALL
        SELECT
        *
        FROM a
    )
) AS projection_equivalent;

-- Проверка дубликатов в заданной проекции.
WITH q AS (
    SELECT
    order_id,
    customer_id,
    order_purchase_timestamp
    FROM olist.orders
    WHERE order_status = 'delivered'
    AND order_purchase_timestamp >= TIMESTAMP '2018-01-01'
    AND order_purchase_timestamp < TIMESTAMP '2018-04-01'
)
SELECT
(
    SELECT
    count(*)
    FROM q
) AS rows_count,
(
    SELECT
    count(*)
    FROM (
        SELECT DISTINCT
        *
        FROM q
    ) AS u
) AS distinct_count;
