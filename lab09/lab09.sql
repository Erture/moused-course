-- Практическая работа № 9. Вариант 1
-- ФИО: __________  Группа: __________
BEGIN;
DROP TABLE IF EXISTS lab.nf_1_returns, lab.nf_1_orders,
    lab.nf_1_customers, lab.nf_1_reasons, lab.nf_1_products;
CREATE TABLE lab.nf_1_customers (
    customer_id text PRIMARY KEY,
    customer_city text NOT NULL
);
CREATE TABLE lab.nf_1_orders (
    order_id text PRIMARY KEY,
    customer_id text NOT NULL REFERENCES lab.nf_1_customers(customer_id)
);
CREATE TABLE lab.nf_1_reasons (
    reason_code text PRIMARY KEY,
    reason_name text NOT NULL
);
CREATE TABLE lab.nf_1_products (
    product_id text PRIMARY KEY,
    category_name text NOT NULL
);
CREATE TABLE lab.nf_1_returns (
    return_id integer PRIMARY KEY,
    order_id text NOT NULL REFERENCES lab.nf_1_orders(order_id),
    reason_code text NOT NULL REFERENCES lab.nf_1_reasons(reason_code),
    product_id text NOT NULL REFERENCES lab.nf_1_products(product_id),
    return_date date NOT NULL
);
-- Синтетические данные для демонстрации нормализации.
INSERT INTO lab.nf_1_customers VALUES ('C1','sao paulo'), ('C2','rio');
INSERT INTO lab.nf_1_orders VALUES ('O1','C1'), ('O2','C1'), ('O3','C2');
INSERT INTO lab.nf_1_reasons VALUES ('R1','Дефект'), ('R2','Не подошёл');
INSERT INTO lab.nf_1_products VALUES ('P1','electronics'), ('P2','furniture');
INSERT INTO lab.nf_1_returns VALUES
    (1,'O1','R1','P1','2018-03-01'),
    (2,'O2','R1','P1','2018-03-02'),
    (3,'O3','R2','P2','2018-03-03'),
    (4,'O1','R2','P2','2018-03-04'),
    (5,'O2','R1','P1','2018-03-05');
-- Восстановление исходного отношения соединением без потерь.
SELECT r.return_id, r.order_id, o.customer_id, c.customer_city,
    r.reason_code, q.reason_name, r.product_id, p.category_name, r.return_date
FROM lab.nf_1_returns r
JOIN lab.nf_1_orders o USING (order_id)
JOIN lab.nf_1_customers c USING (customer_id)
JOIN lab.nf_1_reasons q USING (reason_code)
JOIN lab.nf_1_products p USING (product_id)
ORDER BY r.return_id;
-- Справочные значения хранятся однократно.
SELECT q.reason_code, q.reason_name, COUNT(r.return_id) AS references_count
FROM lab.nf_1_reasons q LEFT JOIN lab.nf_1_returns r USING (reason_code)
GROUP BY q.reason_code, q.reason_name;
COMMIT;
