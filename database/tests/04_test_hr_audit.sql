
-- =========================================
-- HR DATABASE REGRESSION TESTS
-- Test suite 04: Triggers and auditing
-- =========================================

BEGIN;

DO $$
DECLARE
    v_test RECORD;
    v_actual TEXT;
    v_passed INTEGER := 0;
    v_phase INTEGER;
BEGIN

    RAISE NOTICE '================================';
    RAISE NOTICE 'HR AUDIT VALIDATION';
    RAISE NOTICE '================================';

    FOR v_phase IN 1..5 LOOP

        -- Execute the operation for each phase.

        CASE v_phase

            WHEN 1 THEN
                NULL;

            WHEN 2 THEN
                CALL hr.pr_update_employee_salary(
                    103, 9500
                );

            WHEN 3 THEN
                UPDATE hr.employees
                SET salary = 9800
                WHERE employee_id = 103;

            WHEN 4 THEN
                UPDATE hr.employees
                SET salary = 9800
                WHERE employee_id = 103;

            WHEN 5 THEN
                UPDATE hr.employees
                SET salary = 9000
                WHERE employee_id = 103;

        END CASE;


        -- Validate the results of each phase.

        FOR v_test IN
            SELECT *
            FROM (
                VALUES

                -- Phase 1: Initial state

                (
                    1,
                    '01 - Initial salary',
                    'SELECT salary::TEXT
                     FROM hr.employees
                     WHERE employee_id = 103',
                    '9000.00'
                ),
                (
                    1,
                    '02 - Initial audit count',
                    'SELECT COUNT(*)::TEXT
                     FROM hr.salary_audit',
                    '0'
                ),

                -- Phase 2: Procedure update

                (
                    2,
                    '03 - First audit record',
                    'SELECT COUNT(*)::TEXT
                     FROM hr.salary_audit',
                    '1'
                ),
                (
                    2,
                    '04 - Original salary',
                    'SELECT old_salary::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    '9000.00'
                ),
                (
                    2,
                    '05 - New salary',
                    'SELECT new_salary::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    '9500.00'
                ),
                (
                    2,
                    '06 - Salary difference',
                    'SELECT salary_difference::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    '500.00'
                ),
                (
                    2,
                    '07 - Percentage change',
                    'SELECT percentage_change::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    '5.56'
                ),
                (
                    2,
                    '08 - Audit user',
                    'SELECT changed_by::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    SESSION_USER::TEXT
                ),
                (
                    2,
                    '09 - Audit operation',
                    'SELECT operation::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    'UPDATE'
                ),
                (
                    2,
                    '10 - Audit timestamp',
                    'SELECT (
                         changed_at >= transaction_timestamp()
                         AND changed_at <= clock_timestamp()
                     )::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    'true'
                ),

                -- Phase 3: Direct SQL update

                (
                    3,
                    '11 - Second audit record',
                    'SELECT COUNT(*)::TEXT
                     FROM hr.salary_audit',
                    '2'
                ),
                (
                    3,
                    '12 - Second salary difference',
                    'SELECT salary_difference::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    '300.00'
                ),
                (
                    3,
                    '13 - Second percentage change',
                    'SELECT percentage_change::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    '3.16'
                ),

                -- Phase 4: Unchanged salary

                (
                    4,
                    '14 - No redundant audit record',
                    'SELECT COUNT(*)::TEXT
                     FROM hr.salary_audit',
                    '2'
                ),

                -- Phase 5: Salary decrease

                (
                    5,
                    '15 - Negative salary difference',
                    'SELECT salary_difference::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    '-800.00'
                ),
                (
                    5,
                    '16 - Negative percentage change',
                    'SELECT percentage_change::TEXT
                     FROM hr.salary_audit
                     ORDER BY audit_id DESC LIMIT 1',
                    '-8.16'
                ),
                (
                    5,
                    '17 - Audit reporting view',
                    'SELECT COUNT(*)::TEXT
                     FROM hr.vw_salary_audit
                     WHERE employee_id = 103',
                    '3'
                )

            ) AS tests(
                phase,
                test_name,
                sql_query,
                expected_value
            )
            WHERE phase = v_phase
            ORDER BY test_name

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

    END LOOP;

    RAISE NOTICE 'RESULT: % audit tests passed',
        v_passed;

END;
$$;

ROLLBACK;


-- =========================================
-- Automated post-rollback validation
-- =========================================

DO $$
DECLARE
    v_salary NUMERIC;
    v_audit_count BIGINT;
BEGIN

    SELECT salary
    INTO STRICT v_salary
    FROM hr.employees
    WHERE employee_id = 103;

    IF v_salary IS DISTINCT FROM 9000 THEN
        RAISE EXCEPTION
            'FAIL: 18 - Salary not restored';
    END IF;

    RAISE NOTICE
        'PASS: 18 - Salary restored - Result: %',
        v_salary;

    SELECT COUNT(*)
    INTO v_audit_count
    FROM hr.salary_audit;

    IF v_audit_count IS DISTINCT FROM 0 THEN
        RAISE EXCEPTION
            'FAIL: 19 - Audit records not restored';
    END IF;

    RAISE NOTICE
        'PASS: 19 - Audit count restored - Result: %',
        v_audit_count;

    RAISE NOTICE '================================';
    RAISE NOTICE 'RESULT: All 19 audit tests passed';
    RAISE NOTICE '================================';

END;
$$;
