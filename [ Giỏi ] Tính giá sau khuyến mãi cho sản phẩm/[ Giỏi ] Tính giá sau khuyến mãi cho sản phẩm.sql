CREATE TABLE products (
	product_id SERIAL PRIMARY KEY,
	product_name VARCHAR(100),
	price NUMERIC,
	discount_percent INT
);
INSERT INTO products (product_name, price, discount_percent) VALUES
('Laptop Dell Inspiron', 15000000, 10),
('Chuột Logitech', 250000, 5),
('Bàn phím cơ Razer', 1800000, 15),
('Màn hình Samsung 24 inch', 3200000, 20),
('Tai nghe Sony', 1200000, 55);
-- 1. Viết Procedure calculate_discount(p_id INT, OUT p_final_price NUMERIC) để:
-- a. Lấy price và discount_percent của sản phẩm
-- b. Tính giá sau giảm:
--  p_final_price = price - (price * discount_percent / 100)
-- c. Nếu phần trăm giảm giá > 50, thì giới hạn chỉ còn 50%
-- 2. Cập nhật lại cột price trong bảng products thành giá sau giảm
CREATE OR REPLACE PROCEDURE calculate_discount(p_id INT, OUT p_final_price NUMERIC)
LANGUAGE plpgsql
AS $$
DECLARE 
	v_dc INT;
	v_price NUMERIC;
BEGIN
	SELECT discount_percent INTO v_dc FROM products WHERE product_id = p_id;
	SELECT price INTO v_price FROM products WHERE product_id = p_id;
	IF v_dc > 50 THEN
		v_dc := 50;
	END IF;
	p_final_price := v_price - (v_price * v_dc / 100);
	UPDATE products SET price = p_final_price WHERE product_id = p_id;	
END;	
$$

-- 3. Gọi thử:
CALL calculate_discount(5, null);