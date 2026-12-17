-- Практическая работа № 8. Вариант 1
-- ФИО: __________  Группа: __________
BEGIN;
DROP TABLE IF EXISTS lab.return_items, lab.returns, lab.return_reasons;
CREATE TABLE lab.return_reasons (
    reason_code text CONSTRAINT pk_return_reasons PRIMARY KEY,
    reason_name text NOT NULL CONSTRAINT uq_return_reason_name UNIQUE
);
CREATE TABLE lab.returns (
    return_id integer CONSTRAINT pk_returns PRIMARY KEY,
    order_id text NOT NULL,
    reason_code text NOT NULL,
    return_date timestamp NOT NULL,
    CONSTRAINT fk_returns_order FOREIGN KEY (order_id)
        REFERENCES olist.orders(order_id),
    CONSTRAINT fk_returns_reason FOREIGN KEY (reason_code)
        REFERENCES lab.return_reasons(reason_code),
    CONSTRAINT uq_returns_order UNIQUE (return_id, order_id),
    CONSTRAINT ck_returns_date CHECK (return_date >= TIMESTAMP '2016-01-01')
);
CREATE TABLE lab.return_items (
    return_id integer NOT NULL,
    order_id text NOT NULL,
    order_item_id integer NOT NULL,
    qty integer NOT NULL DEFAULT 1,
    CONSTRAINT pk_return_items PRIMARY KEY (return_id, order_item_id),
    CONSTRAINT fk_return_items_return FOREIGN KEY (return_id, order_id)
        REFERENCES lab.returns(return_id, order_id),
    CONSTRAINT fk_return_items_order_item FOREIGN KEY (order_id, order_item_id)
        REFERENCES olist.order_items(order_id, order_item_id),
    CONSTRAINT ck_return_items_qty CHECK (qty = 1)
);
-- Возврат допустим только после фактической доставки.
CREATE OR REPLACE FUNCTION lab.lab08_check_return() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM olist.orders o
        WHERE o.order_id = NEW.order_id
            AND o.order_status = 'delivered'
            AND o.order_delivered_customer_date <= NEW.return_date
    ) THEN
        RAISE EXCEPTION 'Возврат допустим только после доставки';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_lab08_return BEFORE INSERT OR UPDATE ON lab.returns
FOR EACH ROW EXECUTE FUNCTION lab.lab08_check_return();
-- Пять причин и пять возвратов по реальным доставленным заказам.
INSERT INTO lab.return_reasons VALUES
    ('R1','Дефект'), ('R2','Не подошёл'), ('R3','Повреждение'),
    ('R4','Ошибка комплектации'), ('R5','Другая причина');
WITH selected AS (
    SELECT o.order_id, o.order_delivered_customer_date
    FROM olist.orders o
    WHERE o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
        AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id)
    ORDER BY o.order_id LIMIT 5
), numbered AS (
    SELECT *, ROW_NUMBER() OVER (ORDER BY order_id)::integer AS n FROM selected
)
INSERT INTO lab.returns
SELECT n, order_id, 'R' || n, order_delivered_customer_date + INTERVAL '1 day'
FROM numbered;
INSERT INTO lab.return_items (return_id, order_id, order_item_id)
SELECT r.return_id, r.order_id, MIN(i.order_item_id)
FROM lab.returns r JOIN olist.order_items i ON i.order_id = r.order_id
GROUP BY r.return_id, r.order_id;
-- Ошибочные операции (не выполнять):
-- UPDATE lab.return_items SET qty = 0; -- ck_return_items_qty
-- UPDATE lab.returns SET reason_code = 'missing'; -- fk_returns_reason
-- INSERT INTO lab.return_reasons VALUES ('R6','Дефект'); -- uq_return_reason_name
-- Проверка структуры и количества тестовых строк.
SELECT table_name, constraint_name, constraint_type
FROM information_schema.table_constraints
WHERE table_schema = 'lab'
    AND table_name IN ('returns','return_items','return_reasons')
ORDER BY table_name, constraint_name;
SELECT 'returns' AS table_name, COUNT(*) FROM lab.returns
UNION ALL SELECT 'return_items', COUNT(*) FROM lab.return_items
UNION ALL SELECT 'return_reasons', COUNT(*) FROM lab.return_reasons;
COMMIT;
