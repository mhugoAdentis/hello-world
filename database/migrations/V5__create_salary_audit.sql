
SET search_path TO hr;

-- =========================================
-- 1. Create salary audit table
-- =========================================

CREATE TABLE hr.salary_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,

    employee_id INTEGER NOT NULL,

    old_salary NUMERIC(8,2),
    new_salary NUMERIC(8,2),

    salary_difference NUMERIC(10,2),

    percentage_change NUMERIC(15,2),

    changed_at TIMESTAMPTZ NOT NULL
        DEFAULT clock_timestamp(),

    changed_by VARCHAR(128) NOT NULL
        DEFAULT CURRENT_USER,

    operation VARCHAR(10) NOT NULL
);


-- =========================================
-- 2. Create audit index
-- =========================================

CREATE INDEX idx_salary_audit_employee
    ON hr.salary_audit (
        employee_id,
        changed_at DESC
    );


-- =========================================
-- 3. Create trigger function
-- =========================================

CREATE OR REPLACE FUNCTION hr.fn_audit_salary_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    INSERT INTO hr.salary_audit (
        employee_id,
        old_salary,
        new_salary,
        salary_difference,
        percentage_change,
        changed_at,
        changed_by,
        operation
    )
    VALUES (
        NEW.employee_id,
        OLD.salary,
        NEW.salary,
        NEW.salary - OLD.salary,

        ROUND(
            (NEW.salary - OLD.salary)
            / NULLIF(OLD.salary, 0) * 100,
            2
        ),

        clock_timestamp(),
        CURRENT_USER,
        TG_OP
    );

    RETURN NEW;

END;
$$;


-- =========================================
-- 4. Create trigger
-- =========================================

CREATE OR REPLACE TRIGGER trg_employee_salary_audit

AFTER UPDATE OF salary
ON hr.employees

FOR EACH ROW

WHEN (OLD.salary IS DISTINCT FROM NEW.salary)

EXECUTE FUNCTION hr.fn_audit_salary_change();


-- =========================================
-- 5. Create audit reporting view
-- =========================================

CREATE OR REPLACE VIEW hr.vw_salary_audit AS
SELECT
    a.audit_id,
    a.employee_id,
    CONCAT_WS(
        ' ',
        e.first_name,
        e.last_name
    ) AS employee_name,
    a.old_salary,
    a.new_salary,
    a.salary_difference,
    a.percentage_change,
    a.changed_at,
    a.changed_by,
    a.operation
FROM hr.salary_audit a
LEFT JOIN hr.employees e
    ON e.employee_id = a.employee_id;
