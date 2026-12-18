-- V7__add_employee_indexes.sql
--
-- Purpose:
-- Add B-tree indexes to employee foreign key columns
-- to support joins, filtering and hierarchy queries.

SET search_path TO hr;

-- Department lookups
CREATE INDEX idx_employees_department_id
    ON hr.employees (department_id);

-- Job lookups
CREATE INDEX idx_employees_job_id
    ON hr.employees (job_id);

-- Employee hierarchy and manager lookups
CREATE INDEX idx_employees_manager_id
    ON hr.employees (manager_id);
