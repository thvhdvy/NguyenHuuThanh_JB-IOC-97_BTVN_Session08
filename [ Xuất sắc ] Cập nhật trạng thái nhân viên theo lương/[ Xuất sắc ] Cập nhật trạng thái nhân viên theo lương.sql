CREATE TABLE employees (
	emp_id SERIAL PRIMARY KEY,
	emp_name VARCHAR(100),
	department VARCHAR(50),
	salary NUMERIC(10, 2),
	bonus NUMERIC(10,2) DEFAULT 0
);

INSERT INTO employees(emp_name, department, salary) VALUES
('Nguyen Van A', 'HR', 4000),
('Tran Thi B', 'IT', 6000),
('Le Van C', 'Finance', 10500),
('Pham Thi D', 'IT', 8000),
('Do Van E', 'HR', 12000)

-- Tạo procedure update_employee_status với yêu cầu sau:

-- Tham số vào:
-- p_emp_id INT — mã nhân viên
-- Tham số ra:
-- p_status TEXT — trạng thái sau khi cập nhật
-- Yêu cầu xử lý:

-- Nếu nhân viên không tồn tại, ném lỗi "Employee not found"
-- Nếu lương < 5000 → cập nhật status = 'Junior'
-- Nếu lương từ 5000–10000 → cập nhật status = 'Mid-level'
-- Nếu lương > 10000 → cập nhật status = 'Senior’
-- Trả ra p_status sau khi cập nhật

CREATE OR REPLACE PROCEDURE update_employee_status(p_emp_id INT, OUT p_status TEXT)
LANGUAGE plpgsql
AS $$
DECLARE 
	v_salary NUMERIC(10, 2);
BEGIN	
	SELECT salary INTO v_salary FROM employees WHERE emp_id = p_emp_id;
	IF NOT FOUND THEN
		RAISE EXCEPTION 'Employee not found';
	ELSIF v_salary < 5000 THEN
		p_status := 'Junior';
	ELSIF v_salary BETWEEN 5000 AND 10000 THEN
		p_status := 'Mid-level';
	ELSE 
		p_status := 'Senior';
	END IF;
END;
$$;
-- Thực thi thử
CALL update_employee_status(1, NULL);