
BEGIN;

-- =========================================
-- HR RUNTIME AUTHORIZATION TESTS
-- =========================================

SET LOCAL SESSION AUTHORIZATION hr_app_dev;

DO $$
DECLARE
    v_test RECORD;
    v_actual NUMERIC;
    v_denied BOOLEAN;
    v_passed INTEGER := 0;
BEGIN
    RAISE NOTICE '================================';
    RAISE NOTICE 'APPLICATION USER RUNTIME TESTS';
    RAISE NOTICE '================================';

    -- Verify user identity

    IF SESSION_USER <> 'hr_app_dev'
       OR CURRENT_USER <> 'hr_app_dev' THEN
        RAISE EXCEPTION 'FAIL: Incorrect user identity';
    END IF;

    RAISE NOTICE 'PASS: Application user identity';
    v_passed := v_passed + 1;

    -- Dashboard access

    SELECT total_employees
    INTO v_actual
    FROM hr.vw_hr_summary;

    IF v_actual IS DISTINCT FROM 107 THEN
        RAISE EXCEPTION 'FAIL: Dashboard access';
    END IF;

    RAISE NOTICE 'PASS: Dashboard access';
    v_passed := v_passed + 1;

    -- Function execution

    SELECT hr.fn_get_annual_salary(103)
    INTO v_actual;

    IF v_actual IS DISTINCT FROM 108000 THEN
        RAISE EXCEPTION 'FAIL: Salary function';
    END IF;

    RAISE NOTICE 'PASS: Salary function execution';
    v_passed := v_passed + 1;

    -- Operations that must be denied

    FOR v_test IN
        SELECT *
        FROM (
            VALUES
                (
                    'Direct SELECT',
                    'SELECT * FROM hr.employees'
                ),
                (
                    'Direct INSERT',
                    'INSERT INTO hr.employees
                     (employee_id) VALUES (99999)'
                ),
                (
                    'Direct UPDATE',
                    'UPDATE hr.employees
                     SET salary = 9500
                     WHERE employee_id = 103'
                ),
                (
                    'Direct DELETE',
                    'DELETE FROM hr.employees
                     WHERE employee_id = 103'
                ),
                (
                    'Salary procedure',
                    'CALL hr.pr_update_employee_salary
                     (103, 9500)'
                ),
                (
                    'Salary audit access',
                    'SELECT * FROM hr.vw_salary_audit'
                )
        ) AS tests(test_name, sql_statement)
    LOOP
        v_denied := FALSE;

        BEGIN
            EXECUTE v_test.sql_statement;

        EXCEPTION
            WHEN insufficient_privilege THEN
                v_denied := TRUE;
        END;

        IF NOT v_denied THEN
            RAISE EXCEPTION
                'FAIL: % was unexpectedly allowed',
                v_test.test_name;
        END IF;

        RAISE NOTICE
            'PASS: % correctly denied',
            v_test.test_name;

        v_passed := v_passed + 1;

    END LOOP;

    RAISE NOTICE
        'RESULT: % application user tests passed',
        v_passed;
END;
$$;

RESET SESSION AUTHORIZATION;


-- =========================================
-- OPERATOR USER RUNTIME TESTS
-- =========================================

SET LOCAL SESSION AUTHORIZATION hr_operator_dev;

DO $$
DECLARE
    v_test RECORD;
    v_actual NUMERIC;
    v_denied BOOLEAN;
    v_passed INTEGER := 0;
BEGIN
    RAISE NOTICE '================================';
    RAISE NOTICE 'OPERATOR USER RUNTIME TESTS';
    RAISE NOTICE '================================';

    -- Verify user identity

    IF SESSION_USER <> 'hr_operator_dev'
       OR CURRENT_USER <> 'hr_operator_dev' THEN
        RAISE EXCEPTION 'FAIL: Incorrect user identity';
    END IF;

    RAISE NOTICE 'PASS: Operator user identity';
    v_passed := v_passed + 1;

    -- Dashboard access

    SELECT total_employees
    INTO v_actual
    FROM hr.vw_hr_summary;

    IF v_actual IS DISTINCT FROM 107 THEN
        RAISE EXCEPTION 'FAIL: Dashboard access';
    END IF;

    RAISE NOTICE 'PASS: Dashboard access';
    v_passed := v_passed + 1;

    -- Direct table access must be denied

    FOR v_test IN
        SELECT *
        FROM (
            VALUES
                (
                    'Direct SELECT',
                    'SELECT * FROM hr.employees'
                ),
                (
                    'Direct INSERT',
                    'INSERT INTO hr.employees
                     (employee_id) VALUES (99999)'
                ),
                (
                    'Direct UPDATE',
                    'UPDATE hr.employees
                     SET salary = 9500
                     WHERE employee_id = 103'
                ),
                (
                    'Direct DELETE',
                    'DELETE FROM hr.employees
                     WHERE employee_id = 103'
                )
        ) AS tests(test_name, sql_statement)
    LOOP
        v_denied := FALSE;

        BEGIN
            EXECUTE v_test.sql_statement;

        EXCEPTION
            WHEN insufficient_privilege THEN
                v_denied := TRUE;
        END;

        IF NOT v_denied THEN
            RAISE EXCEPTION
                'FAIL: % was unexpectedly allowed',
                v_test.test_name;
        END IF;

        RAISE NOTICE
            'PASS: % correctly denied',
            v_test.test_name;

        v_passed := v_passed + 1;

    END LOOP;

    -- Authorized salary modification

    CALL hr.pr_update_employee_salary(103, 9500);

    SELECT hr.fn_get_annual_salary(103)
    INTO v_actual;

    IF v_actual IS DISTINCT FROM 114000 THEN
        RAISE EXCEPTION 'FAIL: Authorized salary update';
    END IF;

    RAISE NOTICE 'PASS: Authorized salary update';
    v_passed := v_passed + 1;

    -- Verify audit identity and values

    SELECT COUNT(*)
    INTO v_actual
    FROM hr.vw_salary_audit
    WHERE employee_id = 103
      AND old_salary = 9000
      AND new_salary = 9500
      AND changed_by = 'hr_operator_dev'
      AND operation = 'UPDATE';

    IF v_actual IS DISTINCT FROM 1 THEN
        RAISE EXCEPTION 'FAIL: Audit identity';
    END IF;

    RAISE NOTICE 'PASS: Audit identity and salary values';
    v_passed := v_passed + 1;

    RAISE NOTICE
        'RESULT: % operator user tests passed',
        v_passed;
END;
$$;

RESET SESSION AUTHORIZATION;

ROLLBACK;


-- =========================================
-- POST-ROLLBACK VALIDATION
-- =========================================

DO $$
DECLARE
    v_actual NUMERIC;
BEGIN
    SELECT salary
    INTO v_actual
    FROM hr.employees
    WHERE employee_id = 103;

    IF v_actual IS DISTINCT FROM 9000 THEN
        RAISE EXCEPTION 'FAIL: Salary rollback';
    END IF;

    RAISE NOTICE 'PASS: Original salary restored';

    SELECT COUNT(*)
    INTO v_actual
    FROM hr.salary_audit;

    IF v_actual IS DISTINCT FROM 0 THEN
        RAISE EXCEPTION 'FAIL: Audit rollback';
    END IF;

    RAISE NOTICE 'PASS: Audit records rolled back';

    RAISE NOTICE '================================';
    RAISE NOTICE 'RUNTIME SECURITY TESTS COMPLETED';
    RAISE NOTICE '================================';
END;
$$;
