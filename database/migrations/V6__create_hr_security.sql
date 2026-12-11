
-- =========================================
-- 1. Create group roles
-- =========================================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'hr_readonly'
    ) THEN
        CREATE ROLE hr_readonly NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'hr_readwrite'
    ) THEN
        CREATE ROLE hr_readwrite NOLOGIN;
    END IF;
END;
$$;


-- =========================================
-- 2. Remove implicit public permissions
-- =========================================

REVOKE ALL ON SCHEMA hr FROM PUBLIC;

REVOKE ALL ON ALL TABLES
    IN SCHEMA hr FROM PUBLIC;

REVOKE ALL ON ALL SEQUENCES
    IN SCHEMA hr FROM PUBLIC;

REVOKE EXECUTE ON ALL ROUTINES
    IN SCHEMA hr FROM PUBLIC;


-- =========================================
-- 3. Grant read-only access
-- =========================================

GRANT USAGE ON SCHEMA hr TO hr_readonly;

GRANT SELECT ON
    hr.vw_hr_summary,
    hr.vw_department_stats,
    hr.vw_employee_directory,
    hr.vw_job_stats
TO hr_readonly;


-- =========================================
-- 4. Configure reporting functions
-- =========================================

ALTER FUNCTION hr.fn_get_annual_salary(INTEGER)
    SECURITY DEFINER;

ALTER FUNCTION hr.fn_get_annual_salary(INTEGER)
    SET search_path TO pg_catalog, hr, pg_temp;

ALTER FUNCTION hr.fn_get_department_payroll(INTEGER)
    SECURITY DEFINER;

ALTER FUNCTION hr.fn_get_department_payroll(INTEGER)
    SET search_path TO pg_catalog, hr, pg_temp;

ALTER FUNCTION hr.fn_get_department_employees(INTEGER)
    SECURITY DEFINER;

ALTER FUNCTION hr.fn_get_department_employees(INTEGER)
    SET search_path TO pg_catalog, hr, pg_temp;

GRANT EXECUTE ON FUNCTION
    hr.fn_get_annual_salary(INTEGER),
    hr.fn_get_department_payroll(INTEGER),
    hr.fn_get_department_employees(INTEGER)
TO hr_readonly;


-- =========================================
-- 5. Configure read-write access
-- =========================================

GRANT hr_readonly TO hr_readwrite;

GRANT SELECT ON hr.vw_salary_audit
    TO hr_readwrite;

ALTER PROCEDURE hr.pr_update_employee_salary(
    INTEGER, NUMERIC
)
SECURITY DEFINER;

ALTER PROCEDURE hr.pr_update_employee_salary(
    INTEGER, NUMERIC
)
SET search_path TO pg_catalog, hr, pg_temp;

GRANT EXECUTE ON PROCEDURE
    hr.pr_update_employee_salary(INTEGER, NUMERIC)
TO hr_readwrite;


-- =========================================
-- 6. Preserve audit login identity
-- =========================================

ALTER TABLE hr.salary_audit
    ALTER COLUMN changed_by
    SET DEFAULT SESSION_USER;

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
        SESSION_USER,
        TG_OP
    );

    RETURN NEW;
END;
$$;


-- =========================================
-- 7. Secure future routines
-- =========================================

ALTER DEFAULT PRIVILEGES FOR ROLE postgres
    REVOKE EXECUTE ON ROUTINES FROM PUBLIC;
