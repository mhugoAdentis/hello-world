
-- =========================================
-- HR DATABASE REGRESSION TESTS
-- Test suite 05: Security and permissions
-- =========================================

BEGIN;

DO $$
DECLARE
    v_test RECORD;
    v_actual BOOLEAN;
    v_passed INTEGER := 0;
BEGIN

    RAISE NOTICE '================================';
    RAISE NOTICE 'HR SECURITY VALIDATION';
    RAISE NOTICE '================================';

    FOR v_test IN
        SELECT *
        FROM (
            VALUES

            -- Role inheritance

            (
                '01 - Application inherits readonly',
                pg_has_role(
                    'hr_app_dev',
                    'hr_readonly',
                    'USAGE'
                ),
                TRUE
            ),
            (
                '02 - Application cannot inherit readwrite',
                pg_has_role(
                    'hr_app_dev',
                    'hr_readwrite',
                    'MEMBER'
                ),
                FALSE
            ),
            (
                '03 - Operator inherits readwrite',
                pg_has_role(
                    'hr_operator_dev',
                    'hr_readwrite',
                    'USAGE'
                ),
                TRUE
            ),
            (
                '04 - Operator inherits readonly',
                pg_has_role(
                    'hr_operator_dev',
                    'hr_readonly',
                    'USAGE'
                ),
                TRUE
            ),

            -- Reporting views

            (
                '05 - Application can read summary',
                has_table_privilege(
                    'hr_app_dev',
                    'hr.vw_hr_summary',
                    'SELECT'
                ),
                TRUE
            ),
            (
                '06 - Application can read directory',
                has_table_privilege(
                    'hr_app_dev',
                    'hr.vw_employee_directory',
                    'SELECT'
                ),
                TRUE
            ),
            (
                '07 - Operator can read summary',
                has_table_privilege(
                    'hr_operator_dev',
                    'hr.vw_hr_summary',
                    'SELECT'
                ),
                TRUE
            ),

            -- Base table protection

            (
                '08 - Application cannot read base table',
                has_table_privilege(
                    'hr_app_dev',
                    'hr.employees',
                    'SELECT'
                ),
                FALSE
            ),
            (
                '09 - Operator cannot read base table',
                has_table_privilege(
                    'hr_operator_dev',
                    'hr.employees',
                    'SELECT'
                ),
                FALSE
            ),
            (
                '10 - Application cannot insert',
                has_table_privilege(
                    'hr_app_dev',
                    'hr.employees',
                    'INSERT'
                ),
                FALSE
            ),
            (
                '11 - Application cannot update',
                has_table_privilege(
                    'hr_app_dev',
                    'hr.employees',
                    'UPDATE'
                ),
                FALSE
            ),
            (
                '12 - Application cannot delete',
                has_table_privilege(
                    'hr_app_dev',
                    'hr.employees',
                    'DELETE'
                ),
                FALSE
            ),
            (
                '13 - Operator cannot insert',
                has_table_privilege(
                    'hr_operator_dev',
                    'hr.employees',
                    'INSERT'
                ),
                FALSE
            ),
            (
                '14 - Operator cannot update',
                has_table_privilege(
                    'hr_operator_dev',
                    'hr.employees',
                    'UPDATE'
                ),
                FALSE
            ),
            (
                '15 - Operator cannot delete',
                has_table_privilege(
                    'hr_operator_dev',
                    'hr.employees',
                    'DELETE'
                ),
                FALSE
            ),

            -- Routine permissions

            (
                '16 - Application can execute function',
                has_function_privilege(
                    'hr_app_dev',
                    'hr.fn_get_annual_salary(integer)',
                    'EXECUTE'
                ),
                TRUE
            ),
            (
                '17 - Application cannot update salary',
                has_function_privilege(
                    'hr_app_dev',
                    'hr.pr_update_employee_salary(integer,numeric)',
                    'EXECUTE'
                ),
                FALSE
            ),
            (
                '18 - Operator can update salary',
                has_function_privilege(
                    'hr_operator_dev',
                    'hr.pr_update_employee_salary(integer,numeric)',
                    'EXECUTE'
                ),
                TRUE
            ),

            -- Audit permissions

            (
                '19 - Application cannot read audit view',
                has_table_privilege(
                    'hr_app_dev',
                    'hr.vw_salary_audit',
                    'SELECT'
                ),
                FALSE
            ),
            (
                '20 - Operator can read audit view',
                has_table_privilege(
                    'hr_operator_dev',
                    'hr.vw_salary_audit',
                    'SELECT'
                ),
                TRUE
            ),
            (
                '21 - Operator cannot modify audit table',
                has_table_privilege(
                    'hr_operator_dev',
                    'hr.salary_audit',
                    'UPDATE'
                ),
                FALSE
            ),

            -- Schema permissions

            (
                '22 - Application has schema usage',
                has_schema_privilege(
                    'hr_app_dev',
                    'hr',
                    'USAGE'
                ),
                TRUE
            ),
            (
                '23 - Application cannot create objects',
                has_schema_privilege(
                    'hr_app_dev',
                    'hr',
                    'CREATE'
                ),
                FALSE
            ),
            (
                '24 - Operator cannot create objects',
                has_schema_privilege(
                    'hr_operator_dev',
                    'hr',
                    'CREATE'
                ),
                FALSE
            ),

            -- Role attributes

            (
                '25 - Application is not superuser',
                (
                    SELECT rolsuper
                    FROM pg_roles
                    WHERE rolname = 'hr_app_dev'
                ),
                FALSE
            ),
            (
                '26 - Operator is not superuser',
                (
                    SELECT rolsuper
                    FROM pg_roles
                    WHERE rolname = 'hr_operator_dev'
                ),
                FALSE
            ),
            (
                '27 - Readonly role cannot login',
                (
                    SELECT rolcanlogin
                    FROM pg_roles
                    WHERE rolname = 'hr_readonly'
                ),
                FALSE
            ),
            (
                '28 - Readwrite role cannot login',
                (
                    SELECT rolcanlogin
                    FROM pg_roles
                    WHERE rolname = 'hr_readwrite'
                ),
                FALSE
            )

        ) AS tests(
            test_name,
            actual_value,
            expected_value
        )

        ORDER BY test_name

    LOOP

        v_actual := v_test.actual_value;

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
    RAISE NOTICE 'RESULT: % permission tests passed',
        v_passed;
    RAISE NOTICE '================================';

END;
$$;

ROLLBACK;
