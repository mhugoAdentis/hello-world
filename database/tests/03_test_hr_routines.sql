
-- =========================================
-- HR DATABASE REGRESSION TESTS
-- Test suite 03: Functions and procedures
-- =========================================

BEGIN;

DO $$
DECLARE
    v_test RECORD;
    v_actual NUMERIC;
    v_passed INTEGER := 0;
    v_error_message TEXT;
BEGIN

    RAISE NOTICE '================================';
    RAISE NOTICE 'HR ROUTINE VALIDATION';
    RAISE NOTICE '================================';

    -- =====================================
    -- A. Function validation
    -- =====================================

    FOR v_test IN
        SELECT *
        FROM (
            VALUES
            (
                '01 - Annual salary employee 100',
                'SELECT hr.fn_get_annual_salary(100)',
                288000::NUMERIC
            ),
            (
                '02 - Annual salary employee 103',
                'SELECT hr.fn_get_annual_salary(103)',
                108000
            ),
            (
                '04 - IT department payroll',
                'SELECT hr.fn_get_department_payroll(60)',
                28800
            ),
            (
                '05 - Empty department payroll',
                'SELECT hr.fn_get_department_payroll(120)',
                0
            ),
            (
                '06 - Nonexistent department payroll',
                'SELECT hr.fn_get_department_payroll(99999)',
                0
            ),
            (
                '07 - IT department employee count',
                'SELECT COUNT(*)
                 FROM hr.fn_get_department_employees(60)',
                5
            ),
            (
                '08 - Highest IT salary',
                'SELECT MAX(salary)
                 FROM hr.fn_get_department_employees(60)',
                9000
            ),
            (
                '09 - Nonexistent department employees',
                'SELECT COUNT(*)
                 FROM hr.fn_get_department_employees(99999)',
                0
            )
        ) AS tests(
            test_name,
            sql_query,
            expected_value
        )
    LOOP

        EXECUTE v_test.sql_query
        INTO STRICT v_actual;

        IF v_actual IS DISTINCT FROM
           v_test.expected_value THEN

            RAISE EXCEPTION
                'FAIL: % - Expected %, found %',
                v_test.test_name,
                v_test.expected_value,
                v_actual;

        END IF;

        RAISE NOTICE
            'PASS: % - Result: %',
            v_test.test_name,
            v_actual;

        v_passed := v_passed + 1;

    END LOOP;


    -- =====================================
    -- B. Function exception validation
    -- =====================================

    v_error_message := NULL;

    BEGIN

        PERFORM hr.fn_get_annual_salary(99999);

    EXCEPTION
        WHEN SQLSTATE 'P0001' THEN
            GET STACKED DIAGNOSTICS
                v_error_message = MESSAGE_TEXT;
    END;

    IF v_error_message IS DISTINCT FROM
       'Employee 99999 not found' THEN

        RAISE EXCEPTION
            'FAIL: 03 - Unexpected result: %',
            v_error_message;

    END IF;

    RAISE NOTICE
        'PASS: 03 - Nonexistent employee';

    v_passed := v_passed + 1;


    -- =====================================
    -- C. Valid procedure execution
    -- =====================================

    CALL hr.pr_update_employee_salary(103, 9500);

    SELECT salary
    INTO STRICT v_actual
    FROM hr.employees
    WHERE employee_id = 103;

    IF v_actual IS DISTINCT FROM 9500 THEN

        RAISE EXCEPTION
            'FAIL: 10 - Expected salary 9500, found %',
            v_actual;

    END IF;

    RAISE NOTICE
        'PASS: 10 - Valid salary update - Result: %',
        v_actual;

    v_passed := v_passed + 1;


    -- =====================================
    -- D. Invalid procedure executions
    -- =====================================

    FOR v_test IN
        SELECT *
        FROM (
            VALUES
            (
                '11 - Salary above maximum',
                103,
                50000::NUMERIC,
                'Salary must be between %'
            ),
            (
                '12 - Salary below minimum',
                103,
                1000,
                'Salary must be between %'
            ),
            (
                '13 - Negative salary',
                103,
                -100,
                'Salary must be greater than zero'
            ),
            (
                '14 - Zero salary',
                103,
                0,
                'Salary must be greater than zero'
            ),
            (
                '15 - NULL salary',
                103,
                NULL::NUMERIC,
                'Salary must be greater than zero'
            ),
            (
                '16 - Nonexistent employee',
                99999,
                9500,
                'Employee 99999 not found'
            )
        ) AS tests(
            test_name,
            employee_id,
            new_salary,
            expected_error
        )
    LOOP

        v_error_message := NULL;

        BEGIN

            CALL hr.pr_update_employee_salary(
                v_test.employee_id,
                v_test.new_salary
            );

        EXCEPTION
            WHEN SQLSTATE 'P0001' THEN

                GET STACKED DIAGNOSTICS
                    v_error_message = MESSAGE_TEXT;

        END;

        IF v_error_message IS NULL
           OR v_error_message NOT LIKE
              v_test.expected_error THEN

            RAISE EXCEPTION
                'FAIL: % - Expected error: %, actual: %',
                v_test.test_name,
                v_test.expected_error,
                v_error_message;

        END IF;

        -- Confirm rejected operations did not
        -- modify employee 103.

        SELECT salary
        INTO STRICT v_actual
        FROM hr.employees
        WHERE employee_id = 103;

        IF v_actual IS DISTINCT FROM 9500 THEN

            RAISE EXCEPTION
                'FAIL: % - Salary unexpectedly changed',
                v_test.test_name;

        END IF;

        RAISE NOTICE
            'PASS: % - Rejected correctly',
            v_test.test_name;

        v_passed := v_passed + 1;

    END LOOP;

    RAISE NOTICE '================================';
    RAISE NOTICE 'RESULT: % routine tests passed',
        v_passed;
    RAISE NOTICE '================================';

END;
$$;

ROLLBACK;
