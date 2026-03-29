-- Bảng khách hàng (2 triệu records)
CREATE TABLE KhachHang (
    id SERIAL PRIMARY KEY,
    ma_kh VARCHAR(20) UNIQUE NOT NULL,
    ho_ten VARCHAR(100) NOT NULL,
    so_du DECIMAL(15,2) DEFAULT 0.00,
    trang_thai VARCHAR(20) DEFAULT 'ACTIVE',
    created_at TIMESTAMP DEFAULT NOW()
);

-- Bảng tài khoản (3 triệu records - mỗi KH có thể nhiều TK)
CREATE TABLE TaiKhoan (
    id SERIAL PRIMARY KEY,
    ma_tk VARCHAR(20) UNIQUE NOT NULL,
    khach_hang_id INTEGER REFERENCES KhachHang(id),
    so_du DECIMAL(15,2) DEFAULT 0.00,
    loai_tk VARCHAR(50) DEFAULT 'THUONG',
    trang_thai VARCHAR(20) DEFAULT 'ACTIVE',
    created_at TIMESTAMP DEFAULT NOW()
);

-- Bảng giao dịch (20 triệu records)
CREATE TABLE GiaoDich (
    id SERIAL PRIMARY KEY,
    ma_gd VARCHAR(30) UNIQUE NOT NULL,
    tai_khoan_id INTEGER REFERENCES TaiKhoan(id),
    loai_gd VARCHAR(20) NOT NULL, -- 'CHUYEN_TIEN', 'RUT_TIEN', 'GUI_TIEN'
    so_tien DECIMAL(15,2) NOT NULL,
    tai_khoan_doi_tac INTEGER, -- Dùng cho chuyển tiền
    noi_dung TEXT,
    trang_thai VARCHAR(20) DEFAULT 'PENDING',
    created_at TIMESTAMP DEFAULT NOW()
);

-- Bảng lịch sử số dư
CREATE TABLE LichSuSoDu (
    id SERIAL PRIMARY KEY,
    tai_khoan_id INTEGER REFERENCES TaiKhoan(id),
    so_du_truoc DECIMAL(15,2),
    so_du_sau DECIMAL(15,2),
    thoi_gian TIMESTAMP DEFAULT NOW()
);

-- insert bảng khách hàng
INSERT INTO KhachHang (ma_kh, ho_ten, so_du, trang_thai) VALUES
('KH001', 'Nguyen Van A', 5000000, 'ACTIVE'),
('KH002', 'Tran Thi B', 12000000, 'ACTIVE'),
('KH003', 'Le Van C', 3000000, 'INACTIVE'),
('KH004', 'Pham Thi D', 8000000, 'ACTIVE'),
('KH005', 'Hoang Van E', 1500000, 'ACTIVE');

-- insert bảng tài khoản
INSERT INTO TaiKhoan (ma_tk, khach_hang_id, so_du, loai_tk, trang_thai) VALUES
('TK001', 1, 3000000, 'THUONG', 'ACTIVE'),
('TK002', 1, 2000000, 'TIET_KIEM', 'ACTIVE'),
('TK003', 2, 12000000, 'THUONG', 'ACTIVE'),
('TK004', 3, 3000000, 'THUONG', 'INACTIVE'),
('TK005', 4, 8000000, 'VIP', 'ACTIVE'),
('TK006', 5, 1500000, 'THUONG', 'ACTIVE');

-- insert bảng giao dịch
INSERT INTO GiaoDich (ma_gd, tai_khoan_id, loai_gd, so_tien, tai_khoan_doi_tac, noi_dung, trang_thai) VALUES
('GD001', 1, 'GUI_TIEN', 1000000, NULL, 'Nop tien mat', 'SUCCESS'),
('GD002', 1, 'RUT_TIEN', 500000, NULL, 'Rut ATM', 'SUCCESS'),
('GD003', 3, 'CHUYEN_TIEN', 2000000, 1, 'Chuyen tien cho A', 'SUCCESS'),
('GD004', 5, 'GUI_TIEN', 3000000, NULL, 'Nap tien', 'SUCCESS'),
('GD005', 6, 'RUT_TIEN', 200000, NULL, 'Rut tien', 'FAILED');

-- insert bảng lịch sử số dư
INSERT INTO LichSuSoDu (tai_khoan_id, so_du_truoc, so_du_sau) VALUES
(1, 2000000, 3000000),
(1, 3000000, 2500000),
(3, 14000000, 12000000),
(5, 5000000, 8000000),
(6, 1700000, 1500000);


-- PHẦN 1: PROCEDURE CƠ BẢN
-- Procedure chuyển tiền:
-- Chuyển tiền giữa 2 tài khoản
-- Kiểm tra tài khoản tồn tại và ACTIVE
-- Kiểm tra số dư đủ
-- Thực hiện trong transaction
-- Ghi nhận giao dịch
-- Cập nhật số dư 2 tài khoản
-- Xử lý lỗi: Rollback nếu có bất kỳ lỗi nào
CREATE OR REPLACE PROCEDURE chuyen_tien(
    p_ma_tk_nguoi_gui VARCHAR,
    p_ma_tk_nguoi_nhan VARCHAR, 
    p_so_tien DECIMAL,
    p_noi_dung TEXT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE 
	v_id_gui INT;
	v_id_nhan INT;
	v_so_du_gui DECIMAL;
	v_so_du_nhan DECIMAL;
BEGIN
	-- 1. Kiểm tra tài khoản người gửi và nhận
	IF NOT EXISTS (SELECT id FROM TaiKhoan WHERE ma_tk = p_ma_tk_nguoi_gui AND trang_thai = 'ACTIVE')
	OR
	NOT EXISTS (SELECT id FROM TaiKhoan WHERE ma_tk = p_ma_tk_nguoi_nhan AND trang_thai = 'ACTIVE') THEN
		RAISE NOTICE 'Tài khoản không tồn tại hoặc không ACTIVE';
	ELSE
		SELECT id INTO v_id_gui FROM TaiKhoan WHERE ma_tk = p_ma_tk_nguoi_gui;
		SELECT id INTO v_id_nhan FROM TaiKhoan WHERE ma_tk = p_ma_tk_nguoi_nhan;
	END IF;

	-- 2. Kiểm tra số dư
	SELECT so_du INTO v_so_du_gui FROM TaiKhoan WHERE id = v_id_gui;
	IF v_so_du_gui < p_so_tien THEN
		RAISE NOTICE 'Số dư tài khoản không đủ %', v_so_du_gui;
		RETURN;
	ELSE
		RAISE NOTICE 'Chuẩn bị thực hiện giao dịch';
		SELECT so_du INTO v_so_du_nhan FROM TaiKhoan WHERE id = v_id_nhan;
	END IF;

	-- 3. Trừ tiền người gửi
	UPDATE TaiKhoan SET so_du = so_du - p_so_tien WHERE id = v_id_gui;

	-- 4. Cộng tiền người nhận
	UPDATE TaiKhoan SET so_du = so_du + p_so_tien WHERE id = v_id_nhan;

	-- 5. Ghi nhận giao dịch
	INSERT INTO GiaoDich(ma_gd, tai_khoan_id, loai_gd, so_tien, tai_khoan_doi_tac, noi_dung, trang_thai) VALUES
	('GD' || EXTRACT(EPOCH FROM NOW()), v_id_gui, 'CHUYEN TIEN', p_so_tien, v_id_nhan, p_noi_dung, 'SUCCESS');

	-- 6. Ghi lịch sử số dư người gửi
	INSERT INTO lichsusodu(tai_khoan_id, so_du_truoc, so_du_sau) VALUES
	(v_id_gui, v_so_du_gui, v_so_du_gui - p_so_tien);

	-- 7. Ghi lịch sử số dư người nhận
	INSERT INTO lichsusodu(tai_khoan_id, so_du_truoc, so_du_sau) VALUES
	(v_id_nhan, v_so_du_nhan, v_so_du_nhan + p_so_tien);
	RAISE NOTICE 'Giao dịch thành công';
EXCEPTION
	WHEN OTHERS THEN
		RAISE NOTICE 'Có lỗi xảy ra: %', SQLERRM;
		ROLLBACK;
END;
$$;

CALL chuyen_tien('TK001', 'TK002', 5000, 'Chuyen tien an sang');

SELECT * FROM taikhoan;
SELECT * FROM giaodich;
SELECT * FROM lichsusodu


-- Procedure rút tiền:
CREATE OR REPLACE PROCEDURE rut_tien(
    p_ma_tk VARCHAR,
    p_so_tien DECIMAL
)
LANGUAGE plpgsql
AS $$
DECLARE
	v_id INT;
	v_so_du DECIMAL;
BEGIN
	-- 1. Kiểm tra tài khoản
	IF NOT EXISTS (SELECT id FROM TaiKhoan WHERE ma_tk = p_ma_tk AND trang_thai = 'ACTIVE') THEN
		RAISE NOTICE 'Tài khoản không tồn tại hoặc không ACTIVE';
	ELSE
		SELECT id, so_du INTO v_id, v_so_du FROM TaiKhoan WHERE ma_tk = p_ma_tk;
	END IF;

	-- 2. Kiểm tra số dư
	IF v_so_du < p_so_tien THEN
		RAISE NOTICE 'Số dư tài khoản không đủ %', v_so_du;
		RETURN;
	ELSE
		RAISE NOTICE 'Chuẩn bị thực hiện giao dịch';
	END IF;

	-- 3. Cập nhật số tiền
	UPDATE TaiKhoan SET so_du = so_du - p_so_tien WHERE id = v_id;

	-- 4. Ghi nhận giao dịch
	INSERT INTO GiaoDich(ma_gd, tai_khoan_id, loai_gd, so_tien, tai_khoan_doi_tac, noi_dung, trang_thai) VALUES
	('GD' || EXTRACT(EPOCH FROM NOW()), v_id, 'RUT TIEN', p_so_tien, NULL, NULL, 'SUCCESS');

	-- 5. Ghi lịch sử số dư
	INSERT INTO lichsusodu(tai_khoan_id, so_du_truoc, so_du_sau) VALUES
	(v_id, v_so_du, v_so_du - p_so_tien);

	-- 6. Thông báo thành công
	RAISE NOTICE 'Rút tiền thành công!';

EXCEPTION
	WHEN OTHERS THEN
		RAISE NOTICE 'Có lỗi: %', SQLERRM;
	ROLLBACK;
END;
$$;

CALL rut_tien('TK001', 20000);


-- PHẦN 2: PARAMETERS & BIẾN NÂNG CAO
-- Procedure với OUT parameters:
CREATE OR REPLACE PROCEDURE thong_tin_tai_khoan(
    p_ma_tk VARCHAR,
    OUT p_ho_ten VARCHAR,
    OUT p_so_du DECIMAL,
    OUT p_so_giao_dich INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
	SELECT kh.ho_ten, tk.so_du, COUNT(*) AS so_giao_dich INTO p_ho_ten, p_so_du, p_so_giao_dich
	FROM khachhang kh JOIN taikhoan tk ON kh.id = tk.khach_hang_id
	JOIN giaodich gd ON gd.tai_khoan_id = tk.id
	WHERE tk.ma_tk = p_ma_tk
	GROUP BY kh.ho_ten, tk.so_du;
END;
$$;

CALL thong_tin_tai_khoan('TK001', null, null, null);

-- Procedure tính lãi suất với biến phức tạp:
CREATE OR REPLACE PROCEDURE tinh_lai_suat_thang(
    p_thang INTEGER,
    p_nam INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
	v_taikhoan RECORD;
	v_lai NUMERIC;
	v_rate NUMERIC;	
BEGIN
	-- duyệt qua các tài khoản
	FOR v_taikhoan IN SELECT * FROM taikhoan WHERE trang_thai = 'ACTIVE'
	LOOP
		IF v_taikhoan.loai_tk = 'VIP' THEN
            v_rate := 6.0;  -- 6%/năm
        ELSE
            v_rate := 4.0;  -- 4%/năm
        END IF;

        -- Tính lãi tháng
        v_lai := v_taikhoan.so_du * v_rate / 100 / 12;

		-- Cập nhật số dư
        UPDATE TaiKhoan
        SET so_du = so_du + v_lai
        WHERE id = v_taikhoan.id;

		RAISE NOTICE 'TK: %, LAI: %', v_taikhoan.ma_tk, v_lai;
	END LOOP;		
END;
$$;
CALL tinh_lai_suat_thang(3, 2026);

-- PHẦN 3: ĐIỀU KIỆN & LOGIC PHỨC TẠP
-- Procedure phân loại khách hàng:
CREATE OR REPLACE PROCEDURE phan_loai_khach_hang(
	p_ma_kh VARCHAR,
	OUT p_loai VARCHAR 
)
LANGUAGE plpgsql
AS $$
DECLARE
	v_tong NUMERIC;
BEGIN
	-- Lấy tổng số dư
	SELECT SUM(t.so_du) INTO v_tong
	FROM khachhang k JOIN taikhoan t ON t.khach_hang_id = k.id
	WHERE k.ma_kh = p_ma_kh
	GROUP BY k.id;
	-- Xét số dư
	IF v_tong > 1000000000 THEN
		p_loai := 'VIP';
	ELSIF v_tong > 100000000 AND v_tong <= 1000000000 THEN
		p_loai := 'GOLD';
	ELSIF v_tong > 10000000 AND v_tong <= 100000000 THEN
		p_loai := 'SILVER';
	ELSE
		p_loai := 'STANDARD';
	END IF;
END;
$$;
CALL phan_loai_khach_hang('KH002', null)

-- Procedure xử lý phí giao dịch:
CREATE OR REPLACE PROCEDURE ap_dung_phi_giao_dich(
    p_ma_gd VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE 
	v_phi DECIMAL;
	v_loai VARCHAR;
	v_so_tien DECIMAL;
	v_thoi_diem TIMESTAMP;
	v_day INT;
	v_he_so_ngay DECIMAL;
	v_loai_tk VARCHAR;
	v_he_so_loai_tk DECIMAL;
BEGIN
	SELECT loai_gd, so_tien, created_at INTO v_loai, v_so_tien, v_thoi_diem FROM giaodich WHERE ma_gd = p_ma_gd;
	-- 1. Kiểm tra loại giao dịch
	IF v_loai = 'GUI_TIEN' THEN
		v_phi := 0;
		RAISE NOTICE 'Gửi tiền không tính phí: % VNĐ', v_phi;
	ELSIF v_loai = 'CHUYEN_TIEN' THEN
		v_phi := 0.01 * v_so_tien;
		RAISE NOTICE 'Chuyển tiền phí 1 phần trăm: % VNĐ', v_phi;
	ELSIF v_loai = 'RUT_TIEN' THEN
		v_phi := 0.005 * v_so_tien;
		RAISE NOTICE 'Rút tiền phí 0.5 phần trăm: % VNĐ', v_phi;
	END IF;

	-- 2. Kiểm tra thời điểm có cuối tuần 0: CN, 6: thứ 7
	v_day := EXTRACT(DOW FROM v_thoi_diem);
	IF v_day IN (0, 6) THEN
		v_he_so_ngay := 1.2;
		RAISE NOTICE 'Giao dịch cuối tuần +20 phần trăm';
	ELSE
		v_he_so_ngay := 1;
		RAISE NOTICE 'Giao dịch ngày thường';
	END IF;

	-- 3. Kiểm tra loại tài khoản
	SELECT loai_tk INTO v_loai_tk FROM TaiKhoan JOIN GiaoDich ON GiaoDich.tai_khoan_id = TaiKhoan.id;
	IF v_loai_tk = 'VIP' THEN
		v_he_so_loai_tk := 0.8;
		RAISE NOTICE 'Tài khoản VIP, giảm 20 phần trăm';
	ELSE
		v_he_so_loai_tk := 1;
		RAISE NOTICE 'Tài khoản thường';
	END IF;

	-- 4. Tính tổng phí
	RAISE NOTICE 'Tổng phí giao dịch: % VNĐ', v_phi * v_he_so_ngay * v_he_so_loai_tk;
END;
$$;
CALL ap_dung_phi_giao_dich('GD001');

-- PHẦN 4: VÒNG LẶP & XỬ LÝ HÀNG LOẠT
-- Procedure sao kê tự động:
CREATE OR REPLACE PROCEDURE tao_sao_ke_thang(
    p_thang INTEGER,
    p_nam INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE 
	v_taikhoan RECORD;
BEGIN
	FOR v_taikhoan IN 
		SELECT tai_khoan_id, 
		SUM(CASE WHEN loai_gd = 'GUI_TIEN' THEN so_tien ELSE 0 END) AS tong_tien_vao,
		SUM(CASE WHEN loai_gd IN ('RUT_TIEN', 'CHUYEN_TIEN') THEN so_tien ELSE 0 END) AS tong_tien_ra
		FROM giaodich
		WHERE
			EXTRACT(MONTH FROM created_at) = p_thang 
		AND
			EXTRACT(YEAR FROM created_at) = p_nam
		GROUP BY tai_khoan_id
	LOOP
		RAISE NOTICE 'TK: %, Tiền vào: %, Tiền ra: %', v_taikhoan.tai_khoan_id, v_taikhoan.tong_tien_vao, v_taikhoan.tong_tien_ra;
	END LOOP;
END;
$$;

CALL tao_sao_ke_thang(3, 2026);

-- Procedure khóa tài khoản không hoạt động:
CREATE OR REPLACE PROCEDURE khoa_tk_khong_hoat_dong(
    p_so_thang INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE 
	v_tk RECORD;
BEGIN
	FOR v_tk IN
		SELECT tai_khoan_id, MAX(created_at) as v_giao_dich_cuoi
		FROM giaodich
		GROUP BY tai_khoan_id
	LOOP
		IF v_tk.v_giao_dich_cuoi <= NOW() - (p_so_thang || 'months')::interval THEN
			RAISE NOTICE 'Phát hiện tài khoản: % không hoạt động, khoá tài khoản', v_tk.tai_khoan_id;
		END IF;
		-- UPDATE
	END LOOP;
END;
$$;

CALL khoa_tk_khong_hoat_dong(1);


-- PHẦN 5: XỬ LÝ LỖI CHUYÊN NGHIỆP
-- Procedure với exception handling đầy đủ:

CREATE OR REPLACE PROCEDURE gui_tien_an_toan(
    p_ma_tk VARCHAR,
    p_so_tien DECIMAL
)
LANGUAGE plpgsql
AS $$
BEGIN
	-- Tài khoản tồn tại và hoạt động
	IF NOT EXISTS (SELECT * FROM taikhoan WHERE ma_tk = p_ma_tk AND trang_thai = 'ACTIVE') THEN
		RAISE NOTICE 'Tài khoản không tồn tại hoặc bị khoá';
		RETURN;
	END IF;

	-- Số tiền hợp lệ
	IF p_so_tien <= 0 THEN 
		RAISE NOTICE 'Số tiền không hợp lệ';
		RETURN;
	ELSE
		RAISE NOTICE 'Bắt đầu gửi tiền ....';
	END IF;
	
EXCEPTION
	-- Lỗi hệ thống
	WHEN OTHERS THEN
		RAISE NOTICE 'Lỗi hệ thống, vui lòng thử lại sau ...';
END;
$$;

CALL gui_tien_an_toan('TK001', 9000);

-- Procedure ghi log lỗi:
-- Tạo bảng để lưu log
CREATE TABLE log_loi (
    id SERIAL PRIMARY KEY,
    procedure_name VARCHAR(100),
    error_message TEXT,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE OR REPLACE PROCEDURE ghi_log_loi(
    p_procedure_name VARCHAR,
    p_error_message TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
	INSERT INTO log_loi(procedure_name, error_message)
    VALUES (p_procedure_name, p_error_message);
END;
$$;

CALL ghi_log_loi('gui_tien_an_toan', 'Số tiền không hợp lệ');

SELECT * FROM log_loi