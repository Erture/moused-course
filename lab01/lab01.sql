SELECT 'customers' AS table_name, count(*) AS row_count FROM olist.customers
UNION ALL 
SELECT 'geolocation', count(*) FROM olist.geolocation
UNION ALL 
SELECT 'orders', count(*) FROM olist.orders
UNION ALL 
SELECT 'order_items', count(*) FROM olist.order_items
UNION ALL 
SELECT 'order_payments', count(*) FROM olist.order_payments
UNION ALL 
SELECT 'order_reviews', count(*) FROM olist.order_reviews
UNION ALL 
SELECT 'products', count(*) FROM olist.products
UNION ALL 
SELECT 'sellers', count(*) FROM olist.sellers
UNION ALL 
SELECT 'product_category_name_translation', count(*) FROM olist.product_category_name_translation
ORDER BY table_name;


-- Проверяем, что у всех заказов есть привязка к клиенту
SELECT count(*) AS null_customer_ids_in_orders 
FROM olist.orders 
WHERE customer_id IS NULL;

-- Проверяем, что у всех позиций заказов есть привязка к заказу
SELECT count(*) AS null_order_ids_in_items 
FROM olist.order_items 
WHERE order_id IS NULL;

-- Ищем платежи, которые ссылаются на несуществующие заказы
SELECT count(*) AS orphan_items
FROM olist.order_items oi
LEFT JOIN olist.orders o ON o.order_id = oi.order_id
WHERE o.order_id IS NULL;

-- Ищем платежи, которые ссылаются на несуществующие заказы
SELECT count(*) AS orphan_payments
FROM olist.order_payments op
LEFT JOIN olist.orders o ON o.order_id = op.order_id
WHERE o.order_id IS NULL;

-- Ищем отзывы, которые ссылаются на несуществующие заказы 
SELECT count(*) AS orphan_reviews
FROM olist.order_reviews orv
LEFT JOIN olist.orders o ON o.order_id = orv.order_id
WHERE o.order_id IS NULL;

-- Ищем позиции заказов, которые ссылаются на несуществующие товары
SELECT count(*) AS orphan_products
FROM olist.order_items oi
LEFT JOIN olist.products p ON p.product_id = oi.product_id
WHERE p.product_id IS NULL;

-- Ищем позиции заказов, которые ссылаются на несуществующих продавцов
SELECT count(*) AS orphan_sellers
FROM olist.order_items oi
LEFT JOIN olist.sellers s ON s.seller_id = oi.seller_id
WHERE s.seller_id IS NULL;
