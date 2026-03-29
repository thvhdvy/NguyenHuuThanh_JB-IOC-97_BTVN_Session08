CREATE TABLE order_detail (
	id SERIAL PRIMARY KEY,
	order_id INT,
	product_name VARCHAR(100),
	quantity INT,
	unit_price NUMERIC
);

INSERT INTO order_detail (order_id, product_name, quantity, unit_price) VALUES
(1, 'Laptop Dell Inspiron', 1, 15000000),
(1, 'Chuột Logitech', 2, 250000),
(2, 'Bàn phím cơ Razer', 1, 1800000),
(2, 'Màn hình Samsung 24 inch', 2, 3200000),
(3, 'Tai nghe Sony', 1, 1200000);

-- 1. Viết một Stored Procedure có tên calculate_order_total(order_id_input INT, OUT total NUMERIC)
-- a. Tham số order_id_input: mã đơn hàng cần tính
-- b. Tham số total: tổng giá trị đơn hàng
-- 2. Trong Procedure:
-- a. Viết câu lệnh tính tổng tiền theo order_id
CREATE OR REPLACE PROCEDURE calculate_order_total(order_id_input INT, OUT total NUMERIC)
LANGUAGE plpgsql
AS $$
BEGIN
	SELECT quantity*unit_price INTO total
	FROM order_detail
	WHERE order_id = order_id_input;
END;
$$;
-- 3. Gọi Procedure để kiểm tra hoạt động với một order_id cụ thể
CALL calculate_order_total(1, null);
