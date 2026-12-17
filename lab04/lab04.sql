-- Практическая работа № 4
-- ФИО: ____________________
-- Группа: ____________________
-- Вариант: 1
-- Основной запрос: доставка по штатам, customers 1:N orders, orders 1:N items.
-- Алгебра: группировка по штату после выборки delivered и соединения customers, orders и агрегированных items.
WITH items AS (
    SELECT
    order_id,
    count(*) AS item_count
    FROM olist.order_items
    GROUP BY order_id
)
SELECT
c.customer_state,
count(*) AS orders_count,
count(*) FILTER (WHERE o.order_delivered_customer_date > o.order_estimated_delivery_date)
    AS late_orders,
avg(extract(epoch FROM(o.order_delivered_customer_date - o.order_estimated_delivery_date))
    / 86400) AS avg_delay_days,
sum(i.item_count) AS items_count
FROM olist.customers c
JOIN olist.orders o USING(customer_id)
JOIN items i USING(order_id)
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY c.customer_state;

-- LEFT JOIN: orders 1:N reviews; сохраняем заказы без отзывов.
SELECT
o.order_id,
r.review_id
FROM olist.orders o
LEFT JOIN olist.order_reviews r USING(order_id);

-- Антисоединение: заказы без отзывов.
SELECT
o.order_id
FROM olist.orders o
WHERE NOT EXISTS (
    SELECT
    1
    FROM olist.order_reviews r
    WHERE r.order_id = o.order_id
);

-- Ошибочное соединение: orders 1:N items и orders 1:N payments; позиции и платежи перемножаются.
SELECT
count(*) AS multiplied_rows,
sum(i.price + i.freight_value) AS inflated_items_sum,
sum(p.payment_value) AS inflated_payment_sum
FROM olist.orders o
JOIN olist.order_items i USING(order_id)
JOIN olist.order_payments p USING(order_id);

-- Исправление: агрегация до одной строки на заказ; обе связи после агрегации 1:0..1.
WITH i AS (
    SELECT
    order_id,
    sum(price + freight_value) AS total
    FROM olist.order_items
    GROUP BY order_id
),
p AS (
    SELECT
    order_id,
    sum(payment_value) AS total
    FROM olist.order_payments
    GROUP BY order_id
)
SELECT
count(*) AS orders_count,
sum(i.total) AS items_sum,
sum(p.total) AS payment_sum
FROM olist.orders o
JOIN i USING(order_id)
JOIN p USING(order_id);
