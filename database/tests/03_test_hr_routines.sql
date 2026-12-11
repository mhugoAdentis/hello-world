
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
    RAISE NOTICE 'HR ROUTINES VALIDATION';
    RAISE NOTICE '================================';

    -- =====================================
    -- 1. Function return values
    -- =====================================

    FOR v_test IN
        SELECT *
        FROM (
            VALUES
            (
                '01 - Annual salary',
                'SELECT hr.fn_get_annual_salary(100)',
                288000::NUMERIC
            ),
            (
                '02 - IT department payroll',
                'SELECT hr.fn_get_department_payroll(60)',
                28800
            ),
            (
                '03 - Empty department payroll',
                'SELECT hr.fn_get_department_payroll(120)',
                0
            ),
            (
                '04 - IT department employee count',
                'SELECT COUNT(*)
                   FROM hr.fn_get_department_employees(60)',
                5
            ),
            (
                '05 - Highest IT salary',
                'SELECT MAX(salary)
                   FROM hr.fn_get_department_employees(60)',
                9000
            )
        ) AS tests(test_name, test_sql, expected_value)

    LOOP

        EXECUTE v_test.test_sql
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
    -- 2. Function exception handling
    -- =====================================

    v_error_message := NULL;

    BEGIN

        PERFORM hr.fn_get_annual_salary(999999);

    EXCEPTION
        WHEN raise_exception THEN
            v_error_message := SQLERRM;
    END;

    IF v_error_message IS DISTINCT FROM
       'Employee 999999 not found' THEN

        RAISE EXCEPTION
            'FAIL: 06 - Unexpected error: %',
            v_error_message;

    END IF;

    RAISE NOTICE
        'PASS: 06 - Nonexistent employee rejected';

    v_passed := v_passed + 1;


    -- =====================================
    -- 3. Successful procedure execution
    -- =====================================

    CALL hr.pr_update_employee_salary(103, 9500);

    SELECT salary
    INTO STRICT v_actual
    FROM hr.employees
    WHERE employee_id = 103;

    IF v_actual IS DISTINCT FROM 9500 THEN
        RAISE EXCEPTION
            'FAIL: 07 - Expected 9500, found %',
            v_actual;
    END IF;

    RAISE NOTICE
        'PASS: 07 - Valid salary update';

    v_passed := v_passed + 1;


    -- =====================================
    -- 4. Invalid procedure parameters
    -- =====================================

    FOR v_test IN
        SELECT *
        FROM (
            VALUES
            (
                '08 - Salary above maximum',
                103,
                50000::NUMERIC,
                'Salary must be between %'
            ),
            (
                '09 - Salary below minimum',
                103,
                1000,
                'Salary must be between %'
            ),
            (
                '10 - Negative salary',
                103,
                -100,
                'Salary must be greater than zero'
            ),
            (
                '11 - Zero salary',
                103,
                0,
                'Salary must be greater than zero'
            ),
            (
                '12 - NULL salary',
                103,
                NULL::NUMERIC,
                'Salary must be greater than zero'
            ),
            (
                '13 - Nonexistent employee',
                999999,
                5000,
                'Employee 999999 not found'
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
            WHEN raise_exception THEN
                v_error_message := SQLERRM;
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

        RAISE NOTICE
            'PASS: % - Correctly rejected',
            v_test.test_name;

        v_passed := v_passed + 1;

    END LOOP;


    -- =====================================
    -- 5. Verify rejected updates
    -- =====================================

    SELECT salary
    INTO STRICT v_actual
    FROM hr.employees
    WHERE employee_id = 103;

    IF v_actual IS DISTINCT FROM 9500 THEN

        RAISE EXCEPTION
            'FAIL: 14 - Salary changed unexpectedly: %',
            v_actual;

    END IF;

    RAISE NOTICE
        'PASS: 14 - Rejected updates preserved salary';

    v_passed := v_passed + 1;

    RAISE NOTICE '================================';
    RAISE NOTICE 'RESULT: % tests passed', v_passed;
    RAISE NOTICE '================================';

END;
$$;

-- Undo all test modifications

ROLLBACK;


-- =========================================
-- 6. Verify rollback
-- =========================================

DO $$
DECLARE
    v_salary NUMERIC;
BEGIN

    SELECT salary
    INTO STRICT v_salary
    FROM hr.employees
    WHERE employee_id = 103;

    IF v_salary IS DISTINCT FROM 9000 THEN

        RAISE EXCEPTION
            'FAIL: 15 - Rollback failed. Salary: %',
            v_salary;

    END IF;

    RAISE NOTICE
        'PASS: 15 - Original salary restored';

    RAISE NOTICE '================================';
    RAISE NOTICE 'FINAL RESULT: 15 tests passed';
    RAISE NOTICE '================================';

END;
$$;
