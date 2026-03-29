CREATE TABLE employees (
	emp_id SERIAL PRIMARY KEY,
	emp_name VARCHAR(100),
	job_level INT,
	salary NUMERIC
);
INSERT INTO employees (emp_name, job_level, salary) VALUES
('Nguyen Van A', 1, 8000000),
('Tran Thi B', 2, 12000000),
('Le Van C', 3, 18000000),
('Pham Thi D', 1, 7500000),
('Hoang Van E', 2, 13000000);

-- 1. Tạo Procedure adjust_salary(p_emp_id INT, OUT p_new_salary NUMERIC) để:
-- a. Nhận emp_id của nhân viên
-- b. Cập nhật lương theo quy tắc trên
-- c. Trả về p_new_salary (lương mới) sau khi cập nhật
CREATE OR REPLACE PROCEDURE adjust_salary(p_emp_id INT, OUT p_new_salary NUMERIC)
LANGUAGE plpgsql
AS $$
DECLARE 
	l_new_salary NUMERIC;
	l_job_level INT;
	l_current_salary NUMERIC;
BEGIN
	SELECT job_level INTO l_job_level FROM employees WHERE emp_id = p_emp_id;
	SELECT salary INTO l_current_salary FROM employees WHERE emp_id = p_emp_id;
	IF l_job_level = 1 THEN
		l_new_salary := 1.05;
	ELSIF l_job_level = 2 THEN
		l_new_salary := 1.1;
	ELSE 
		l_new_salary := 1.15;
	END IF;
	p_new_salary := l_current_salary * l_new_salary;
	UPDATE employees SET salary = p_new_salary WHERE emp_id = p_emp_id;
END;
$$;
-- 2. Thực thi thử
CALL adjust_salary(3, null);
