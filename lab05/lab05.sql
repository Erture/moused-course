-- Практическая работа № 5
-- ФИО: ____________________
-- Группа: ____________________
-- Вариант: 1
-- Деление через двойной NOT EXISTS.
WITH target_states(state) AS (
    VALUES ('SP'),
    ('RJ'),
    ('MG')
),
sales AS (
    SELECT DISTINCT
    p.product_category_name AS category,
    c.customer_state AS state,
    o.order_id
    FROM olist.products p
    JOIN olist.order_items i USING(product_id)
    JOIN olist.orders o USING(order_id)
    JOIN olist.customers c USING(customer_id)
    WHERE o.order_status = 'delivered'
    AND p.product_category_name IS NOT NULL
),
categories AS (
    SELECT DISTINCT
    category
    FROM sales
)
SELECT
category
FROM categories c
WHERE NOT EXISTS (
    SELECT
    1
    FROM target_states t
    WHERE NOT EXISTS (
        SELECT
        1
        FROM sales s
        WHERE s.category = c.category
        AND s.state = t.state
    )
);

-- Деление через GROUP BY/HAVING.
WITH target_states(state) AS (
    VALUES ('SP'),
    ('RJ'),
    ('MG')
),
sales AS (
    SELECT DISTINCT
    p.product_category_name AS category,
    c.customer_state AS state,
    o.order_id
    FROM olist.products p
    JOIN olist.order_items i USING(product_id)
    JOIN olist.orders o USING(order_id)
    JOIN olist.customers c USING(customer_id)
    WHERE o.order_status = 'delivered'
    AND p.product_category_name IS NOT NULL
),
categories AS (
    SELECT DISTINCT
    category
    FROM sales
)
SELECT
c.category
FROM categories c
LEFT JOIN sales s
ON s.category = c.category
AND s.state IN (
    SELECT
    state
    FROM target_states
)
GROUP BY c.category
HAVING count(DISTINCT s.state) = (
    SELECT
    count(*)
    FROM target_states
);

-- Деление через EXCEPT.
WITH target_states(state) AS (
    VALUES ('SP'),
    ('RJ'),
    ('MG')
),
sales AS (
    SELECT DISTINCT
    p.product_category_name AS category,
    c.customer_state AS state,
    o.order_id
    FROM olist.products p
    JOIN olist.order_items i USING(product_id)
    JOIN olist.orders o USING(order_id)
    JOIN olist.customers c USING(customer_id)
    WHERE o.order_status = 'delivered'
    AND p.product_category_name IS NOT NULL
),
categories AS (
    SELECT DISTINCT
    category
    FROM sales
)
SELECT
category
FROM categories c
WHERE NOT EXISTS (
    SELECT
    state
    FROM target_states
    EXCEPT
    SELECT
    state
    FROM sales s
    WHERE s.category = c.category
);

-- Проверка эквивалентности в обе стороны.
WITH target_states(state) AS (
    VALUES ('SP'),
    ('RJ'),
    ('MG')
),
sales AS (
    SELECT DISTINCT
    p.product_category_name AS category,
    c.customer_state AS state,
    o.order_id
    FROM olist.products p
    JOIN olist.order_items i USING(product_id)
    JOIN olist.orders o USING(order_id)
    JOIN olist.customers c USING(customer_id)
    WHERE o.order_status = 'delivered'
    AND p.product_category_name IS NOT NULL
),
categories AS (
    SELECT DISTINCT
    category
    FROM sales
),
a AS (
    SELECT
    category
    FROM categories c
    WHERE NOT EXISTS (
        SELECT
        1
        FROM target_states t
        WHERE NOT EXISTS (
            SELECT
            1
            FROM sales s
            WHERE s.category = c.category
            AND s.state = t.state
        )
    )
),
b AS (
    SELECT
    c.category
    FROM categories c
    LEFT JOIN sales s
    ON s.category = c.category
    AND s.state IN (
        SELECT
        state
        FROM target_states
    )
    GROUP BY c.category
    HAVING count(DISTINCT s.state) = (
        SELECT
        count(*)
        FROM target_states
    )
),
d AS (
    SELECT
    category
    FROM categories c
    WHERE NOT EXISTS (
        SELECT
        state
        FROM target_states
        EXCEPT
        SELECT
        state
        FROM sales s
        WHERE s.category = c.category
    )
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
) AS a_equals_b,
NOT EXISTS (
    (
        SELECT
        *
        FROM a
        EXCEPT
        SELECT
        *
        FROM d
    )
    UNION ALL (
        SELECT
        *
        FROM d
        EXCEPT
        SELECT
        *
        FROM a
    )
) AS a_equals_except;

-- Диагностика первой найденной категории.
WITH target_states(state) AS (
    VALUES ('SP'),
    ('RJ'),
    ('MG')
),
sales AS (
    SELECT DISTINCT
    p.product_category_name AS category,
    c.customer_state AS state,
    o.order_id
    FROM olist.products p
    JOIN olist.order_items i USING(product_id)
    JOIN olist.orders o USING(order_id)
    JOIN olist.customers c USING(customer_id)
    WHERE o.order_status = 'delivered'
    AND p.product_category_name IS NOT NULL
),
categories AS (
    SELECT DISTINCT
    category
    FROM sales
),
found AS (
    SELECT
    category
    FROM categories c
    WHERE NOT EXISTS (
        SELECT
        1
        FROM target_states t
        WHERE NOT EXISTS (
            SELECT
            1
            FROM sales s
            WHERE s.category = c.category
            AND s.state = t.state
        )
    )
)
SELECT
category,
state,
count(DISTINCT order_id) AS orders_count
FROM sales
WHERE category = (
    SELECT
    min(category)
    FROM found
)
AND state IN (
    SELECT
    state
    FROM target_states
)
GROUP BY category,
state
ORDER BY state;

-- Пустой делитель: универсальное условие истинно для всех категорий исходного множества.
WITH target_states(state) AS (
    SELECT
    NULL::text
    WHERE FALSE
),
sales AS (
    SELECT DISTINCT
    p.product_category_name AS category,
    c.customer_state AS state,
    o.order_id
    FROM olist.products p
    JOIN olist.order_items i USING(product_id)
    JOIN olist.orders o USING(order_id)
    JOIN olist.customers c USING(customer_id)
    WHERE o.order_status = 'delivered'
    AND p.product_category_name IS NOT NULL
),
categories AS (
    SELECT DISTINCT
    category
    FROM sales
),
a AS (
    SELECT
    category
    FROM categories c
    WHERE NOT EXISTS (
        SELECT
        1
        FROM target_states t
        WHERE NOT EXISTS (
            SELECT
            1
            FROM sales s
            WHERE s.category = c.category
            AND s.state = t.state
        )
    )
),
b AS (
    SELECT
    c.category
    FROM categories c
    LEFT JOIN sales s
    ON s.category = c.category
    AND s.state IN (
        SELECT
        state
        FROM target_states
    )
    GROUP BY c.category
    HAVING count(DISTINCT s.state) = (
        SELECT
        count(*)
        FROM target_states
    )
),
d AS (
    SELECT
    category
    FROM categories c
    WHERE NOT EXISTS (
        SELECT
        state
        FROM target_states
        EXCEPT
        SELECT
        state
        FROM sales s
        WHERE s.category = c.category
    )
)
SELECT
(
    SELECT
    count(*)
    FROM categories
) AS categories_count,
(
    SELECT
    count(*)
    FROM a
) AS double_not_exists_count,
(
    SELECT
    count(*)
    FROM b
) AS having_count,
(
    SELECT
    count(*)
    FROM d
) AS except_count;

-- Дополнительное задание: продавцы во всех трёх штатах.
WITH target_states(state) AS (
    VALUES ('SP'),
    ('RJ'),
    ('MG')
)
SELECT
i.seller_id
FROM olist.order_items i
JOIN olist.orders o USING(order_id)
JOIN olist.customers c USING(customer_id)
WHERE o.order_status = 'delivered'
AND c.customer_state IN (
    SELECT
    state
    FROM target_states
)
GROUP BY i.seller_id
HAVING count(DISTINCT c.customer_state) = (
    SELECT
    count(*)
    FROM target_states
);
