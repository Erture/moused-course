-- Практическая работа № 6
-- ФИО: ____________________
-- Группа: ____________________
-- Вариант: 1
-- Выручка = сумма price без доставки; все продавцы, включая нулевую выручку.
-- Основное решение: скалярный и коррелированный EXISTS.
WITH revenue AS (
    SELECT
    s.seller_id,
    coalesce(sum(i.price), 0) AS revenue
    FROM olist.sellers s
    LEFT JOIN olist.order_items i USING(seller_id)
    GROUP BY s.seller_id
)
SELECT
seller_id,
revenue
FROM revenue r
WHERE revenue > (
    SELECT
    avg(revenue)
    FROM revenue
)
AND EXISTS (
    SELECT
    1
    FROM olist.order_items i
    WHERE i.seller_id = r.seller_id
)
ORDER BY revenue DESC,
seller_id;

-- Альтернатива: предварительная агрегация и JOIN.
WITH revenue AS (
    SELECT
    s.seller_id,
    coalesce(sum(i.price), 0) AS revenue
    FROM olist.sellers s
    LEFT JOIN olist.order_items i USING(seller_id)
    GROUP BY s.seller_id
)
SELECT
r.seller_id,
r.revenue
FROM revenue r
CROSS JOIN (
    SELECT
    avg(revenue) AS avg_revenue
    FROM revenue
) a
WHERE r.revenue > a.avg_revenue
ORDER BY r.revenue DESC,
r.seller_id;

-- EXCEPT в обе стороны.
WITH revenue AS (
    SELECT
    s.seller_id,
    coalesce(sum(i.price), 0) AS revenue
    FROM olist.sellers s
    LEFT JOIN olist.order_items i USING(seller_id)
    GROUP BY s.seller_id
),
a AS (
    SELECT
    seller_id,
    revenue
    FROM revenue r
    WHERE revenue > (
        SELECT
        avg(revenue)
        FROM revenue
    )
    AND EXISTS (
        SELECT
        1
        FROM olist.order_items i
        WHERE i.seller_id = r.seller_id
    )
),
b AS (
    SELECT
    r.seller_id,
    r.revenue
    FROM revenue r
    CROSS JOIN (
        SELECT
        avg(revenue) AS avg_revenue
        FROM revenue
    ) a
    WHERE r.revenue > a.avg_revenue
)
SELECT
NOT EXISTS (
    (
        SELECT
        *
        FROM a
        EXCEPT
        SELECT
        *
        FROM b
    )
    UNION ALL (
        SELECT
        *
        FROM b
        EXCEPT
        SELECT
        *
        FROM a
    )
) AS equivalent;

-- ALL: продавцы с максимальной выручкой.
WITH revenue AS (
    SELECT
    s.seller_id,
    coalesce(sum(i.price), 0) AS revenue
    FROM olist.sellers s
    LEFT JOIN olist.order_items i USING(seller_id)
    GROUP BY s.seller_id
)
SELECT
seller_id,
revenue
FROM revenue
WHERE revenue >= ALL (
    SELECT
    revenue
    FROM revenue
);
