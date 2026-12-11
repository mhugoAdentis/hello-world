
-- =========================================
-- HR DATABASE REGRESSION TESTS
-- Test suite 02: Reporting views
-- =========================================

DO $$
DECLARE
    v_test RECORD;
    v_actual NUMERIC;
    v_passed INTEGER := 0;
BEGIN

    RAISE NOTICE '================================';
    RAISE NOTICE 'HR REPORTING VIEWS VALIDATION';
    RAISE NOTICE '================================';

    FOR v_test IN
        SELECT *
        FROM (
            VALUES

            -- HR Summary

            (
                '01 - Summary row count',
                'SELECT COUNT(*) FROM hr.vw_hr_summary',
                1::NUMERIC
            ),
            (
                '02 - Total employees',
                'SELECT total_employees FROM hr.vw_hr_summary',
                107
            ),
            (
                '03 - Total departments',
                'SELECT total_departments FROM hr.vw_hr_summary',
                27
            ),
            (
                '04 - Total countries',
                'SELECT total_countries FROM hr.vw_hr_summary',
                25
            ),
            (
                '05 - Total jobs',
                'SELECT total_jobs FROM hr.vw_hr_summary',
                19
            ),
            (
                '06 - Average salary',
                'SELECT average_salary FROM hr.vw_hr_summary',
                6461.83
            ),
            (
                '07 - Total payroll',
                'SELECT total_payroll FROM hr.vw_hr_summary',
                691416
            ),

            -- Department statistics

            (
                '08 - Department row count',
                'SELECT COUNT(*) FROM hr.vw_department_stats',
                27
            ),
            (
                '09 - Assigned employees',
                'SELECT SUM(total_employees)
                   FROM hr.vw_department_stats',
                106
            ),
            (
                '10 - IT department employees',
                'SELECT total_employees
                   FROM hr.vw_department_stats
                  WHERE department_id = 60',
                5
            ),
            (
                '11 - IT department payroll',
                'SELECT total_payroll
                   FROM hr.vw_department_stats
                  WHERE department_id = 60',
                28800
            ),

            -- Employee directory

            (
                '12 - Employee directory count',
                'SELECT COUNT(*)
                   FROM hr.vw_employee_directory',
                107
            ),
            (
                '13 - Unique employees',
                'SELECT COUNT(DISTINCT employee_id)
                   FROM hr.vw_employee_directory',
                107
            ),
            (
                '14 - Employee manager relationship',
                'SELECT COUNT(*)
                   FROM hr.vw_employee_directory
                  WHERE employee_id = 103
                    AND manager_id = 102
                    AND full_name = ''Alexander Hunold''
                    AND manager_name = ''Lex De Haan''',
                1
            ),

            -- Job statistics

            (
                '15 - Job row count',
                'SELECT COUNT(*) FROM hr.vw_job_stats',
                19
            ),
            (
                '16 - Employees grouped by job',
                'SELECT SUM(total_employees)
                   FROM hr.vw_job_stats',
                107
            ),
            (
                '17 - Payroll reconciliation',
                'SELECT
                    (SELECT SUM(salary)
                       FROM hr.vw_employee_directory)
                    -
                    (SELECT total_payroll
                       FROM hr.vw_hr_summary)',
                0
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

    RAISE NOTICE '================================';
    RAISE NOTICE 'RESULT: % tests passed', v_passed;
    RAISE NOTICE '================================';

END;
$$;
