
-- =========================================
-- HR DATABASE REGRESSION TESTS
-- Test suite 01: Data validation
-- =========================================

DO $$
DECLARE
    v_test RECORD;
    v_actual BIGINT;
    v_passed INTEGER := 0;
BEGIN

    RAISE NOTICE '================================';
    RAISE NOTICE 'HR DATA VALIDATION';
    RAISE NOTICE '================================';

    FOR v_test IN
        SELECT *
        FROM (
            VALUES
                ('regions',      4),
                ('countries',   25),
                ('locations',   23),
                ('jobs',        19),
                ('departments', 27),
                ('employees',  107),
                ('job_history', 10)
        ) AS tests(table_name, expected_count)
    LOOP

        EXECUTE format(
            'SELECT COUNT(*) FROM hr.%I',
            v_test.table_name
        )
        INTO v_actual;

        IF v_actual IS DISTINCT FROM
           v_test.expected_count THEN

            RAISE EXCEPTION
                'FAIL: % - Expected %, found %',
                v_test.table_name,
                v_test.expected_count,
                v_actual;

        END IF;

        RAISE NOTICE
            'PASS: % - % records',
            v_test.table_name,
            v_actual;

        v_passed := v_passed + 1;

    END LOOP;

    RAISE NOTICE '================================';
    RAISE NOTICE 'RESULT: % tests passed', v_passed;
    RAISE NOTICE '================================';

END;
$$;
