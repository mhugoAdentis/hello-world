-- 07_test_hr_indexes.sql
--
-- Purpose:
-- Validate employee indexes introduced by V1 and V7.

DO $$
DECLARE
    v_test RECORD;
    v_actual INTEGER;
    v_passed INTEGER := 0;
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE 'HR INDEX VALIDATION TESTS';
    RAISE NOTICE '========================================';

    -- Test 1: Total number of employee indexes

    SELECT COUNT(*)
    INTO v_actual
    FROM pg_index
    WHERE indrelid = 'hr.employees'::regclass;

    IF v_actual <> 5 THEN
        RAISE EXCEPTION
            'FAIL: Expected 5 employee indexes, found %',
            v_actual;
    END IF;

    v_passed := v_passed + 1;

    RAISE NOTICE
        'PASS: Employee index count = %',
        v_actual;

    -- Tests 2-6: Validate individual index definitions

    FOR v_test IN
        SELECT *
        FROM (
            VALUES
                ('employees_pkey',
                 'employee_id', TRUE, TRUE),

                ('employees_email_key',
                 'email', TRUE, FALSE),

                ('idx_employees_department_id',
                 'department_id', FALSE, FALSE),

                ('idx_employees_job_id',
                 'job_id', FALSE, FALSE),

                ('idx_employees_manager_id',
                 'manager_id', FALSE, FALSE)

        ) AS t (
            index_name,
            column_name,
            is_unique,
            is_primary
        )
    LOOP

        SELECT COUNT(*)
        INTO v_actual
        FROM pg_index i
        JOIN pg_class idx
            ON idx.oid = i.indexrelid
        JOIN pg_am am
            ON am.oid = idx.relam
        JOIN pg_attribute a
            ON a.attrelid = i.indrelid
           AND a.attnum = i.indkey[0]
        WHERE i.indrelid = 'hr.employees'::regclass
          AND idx.relname = v_test.index_name
          AND a.attname = v_test.column_name
          AND am.amname = 'btree'
          AND i.indisunique = v_test.is_unique
          AND i.indisprimary = v_test.is_primary
          AND i.indisvalid
          AND i.indisready
          AND i.indislive
          AND i.indnatts = 1
          AND i.indnkeyatts = 1
          AND i.indpred IS NULL
          AND i.indexprs IS NULL;

        IF v_actual <> 1 THEN
            RAISE EXCEPTION
                'FAIL: Missing or incorrect index % on column %',
                v_test.index_name,
                v_test.column_name;
        END IF;

        v_passed := v_passed + 1;

        RAISE NOTICE
            'PASS: Index % on column %',
            v_test.index_name,
            v_test.column_name;

    END LOOP;

    RAISE NOTICE '========================================';
    RAISE NOTICE 'PASSED ASSERTIONS: %', v_passed;
    RAISE NOTICE 'ALL HR INDEX TESTS PASSED';
    RAISE NOTICE '========================================';

END;
$$;