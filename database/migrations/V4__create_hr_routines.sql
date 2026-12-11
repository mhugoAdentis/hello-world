
SET search_path TO hr;

-- =========================================
-- FUNCTION 1: Annual employee salary
-- =========================================

CREATE OR REPLACE FUNCTION hr.fn_get_annual_salary(
    p_employee_id INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_salary NUMERIC;
BEGIN
    SELECT salary
    INTO STRICT v_salary
    FROM hr.employees
    WHERE employee_id = p_employee_id;

    RETURN v_salary * 12;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE EXCEPTION
            'Employee % not found', p_employee_id;
END;
$$;


-- =========================================
-- FUNCTION 2: Department payroll
-- =========================================

CREATE OR REPLACE FUNCTION hr.fn_get_department_payroll(
    p_department_id INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_payroll NUMERIC;
BEGIN
    SELECT COALESCE(SUM(salary), 0)
    INTO v_payroll
    FROM hr.employees
    WHERE department_id = p_department_id;

    RETURN v_payroll;
END;
$$;


-- =========================================
-- FUNCTION 3: Return employee records
-- =========================================

CREATE OR REPLACE FUNCTION hr.fn_get_department_employees(
    p_department_id INTEGER
)
RETURNS TABLE (
    employee_id INTEGER,
    full_name TEXT,
    job_title VARCHAR(35),
    salary NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        e.employee_id,
        CONCAT_WS(' ', e.first_name, e.last_name),
        j.job_title,
        e.salary
    FROM hr.employees e
    JOIN hr.jobs j
        ON j.job_id = e.job_id
    WHERE e.department_id = p_department_id
    ORDER BY e.salary DESC;
END;
$$;


-- =========================================
-- PROCEDURE: Update employee salary
-- =========================================

CREATE OR REPLACE PROCEDURE hr.pr_update_employee_salary(
    p_employee_id INTEGER,
    p_new_salary NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_old_salary NUMERIC;
    v_min_salary NUMERIC;
    v_max_salary NUMERIC;
BEGIN
    SELECT
        e.salary,
        j.min_salary,
        j.max_salary
    INTO STRICT
        v_old_salary,
        v_min_salary,
        v_max_salary
    FROM hr.employees e
    JOIN hr.jobs j
        ON j.job_id = e.job_id
    WHERE e.employee_id = p_employee_id
    FOR UPDATE OF e;

    IF p_new_salary IS NULL OR p_new_salary <= 0 THEN
        RAISE EXCEPTION
            'Salary must be greater than zero';
    END IF;

    IF p_new_salary < v_min_salary
       OR p_new_salary > v_max_salary THEN

        RAISE EXCEPTION
            'Salary must be between % and %',
            v_min_salary,
            v_max_salary;
    END IF;

    UPDATE hr.employees
    SET salary = p_new_salary
    WHERE employee_id = p_employee_id;

    RAISE NOTICE
        'Employee %: salary updated from % to %',
        p_employee_id,
        v_old_salary,
        p_new_salary;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE EXCEPTION
            'Employee % not found', p_employee_id;
END;
$$;
