CREATE TABLE inventory (
	product_id SERIAL PRIMARY KEY,
	product_name VARCHAR(100),
	quantity INT
);

INSERT INTO inventory (product_name, quantity) VALUES
('Laptop Dell Inspiron', 10),
('Chuột Logitech', 50),
('Bàn phím cơ Razer', 30),
('Màn hình Samsung 24 inch', 20),
('Tai nghe Sony', 40);

-- 1. Viết một Procedure có tên check_stock(p_id INT, p_qty INT) để:
-- a. Kiểm tra xem sản phẩm có đủ hàng không
-- b. Nếu quantity < p_qty, in ra thông báo lỗi bằng RAISE EXCEPTION ‘Không đủ hàng trong kho’
CREATE OR REPLACE PROCEDURE check_stock(p_id INT, p_qty INT)
LANGUAGE plpgsql
AS $$
DECLARE 
	tmp_quantity INT;
BEGIN
	SELECT quantity INTO tmp_quantity 
	FROM inventory WHERE product_id = p_id;
	IF p_qty <= tmp_quantity THEN
		RAISE NOTICE 'Đủ hàng';
	ELSE
		RAISE NOTICE 'Không đủ hàng trong kho';
	END IF;
END;
$$;
-- 2. Gọi Procedure với các trường hợp:
-- a. Một sản phẩm có đủ hàng
CALL check_stock(1, 5);
-- b. Một sản phẩm không đủ hàng
CALL check_stock(1, 15);
