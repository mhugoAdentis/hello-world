
-- V1: Create HR database tables
-- Database: PostgreSQL

CREATE SCHEMA IF NOT EXISTS hr;

SET search_path TO hr;

-- REGIONS
CREATE TABLE regions (
    region_id NUMERIC(10) PRIMARY KEY,
    region_name VARCHAR(25)
);

-- COUNTRIES
CREATE TABLE countries (
    country_id CHAR(2) PRIMARY KEY,
    country_name VARCHAR(40),
    region_id NUMERIC(10),
    CONSTRAINT country_region_fk
        FOREIGN KEY (region_id)
        REFERENCES regions(region_id)
);

-- LOCATIONS
CREATE TABLE locations (
    location_id INTEGER PRIMARY KEY,
    street_address VARCHAR(40),
    postal_code VARCHAR(12),
    city VARCHAR(30) NOT NULL,
    state_province VARCHAR(25),
    country_id CHAR(2),
    CONSTRAINT location_country_fk
        FOREIGN KEY (country_id)
        REFERENCES countries(country_id)
);

-- JOBS
CREATE TABLE jobs (
    job_id VARCHAR(10) PRIMARY KEY,
    job_title VARCHAR(35) NOT NULL,
    min_salary NUMERIC(8,2),
    max_salary NUMERIC(8,2)
);

-- DEPARTMENTS
CREATE TABLE departments (
    department_id INTEGER PRIMARY KEY,
    department_name VARCHAR(30) NOT NULL,
    manager_id INTEGER,
    location_id INTEGER,
    CONSTRAINT department_location_fk
        FOREIGN KEY (location_id)
        REFERENCES locations(location_id)
);

-- EMPLOYEES
CREATE TABLE employees (
    employee_id INTEGER PRIMARY KEY,
    first_name VARCHAR(20),
    last_name VARCHAR(25) NOT NULL,
    email VARCHAR(25) NOT NULL UNIQUE,
    phone_number VARCHAR(20),
    hire_date DATE NOT NULL,
    job_id VARCHAR(10) NOT NULL,
    salary NUMERIC(8,2) CHECK (salary > 0),
    commission_pct NUMERIC(2,2),
    manager_id INTEGER,
    department_id INTEGER,

    CONSTRAINT employee_job_fk
        FOREIGN KEY (job_id)
        REFERENCES jobs(job_id),

    CONSTRAINT employee_department_fk
        FOREIGN KEY (department_id)
        REFERENCES departments(department_id),

    CONSTRAINT employee_manager_fk
        FOREIGN KEY (manager_id)
        REFERENCES employees(employee_id)
);

-- Department manager relationship
ALTER TABLE departments
ADD CONSTRAINT department_manager_fk
    FOREIGN KEY (manager_id)
    REFERENCES employees(employee_id);

-- JOB HISTORY
CREATE TABLE job_history (
    employee_id INTEGER NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    job_id VARCHAR(10) NOT NULL,
    department_id INTEGER,

    CONSTRAINT job_history_pk
        PRIMARY KEY (employee_id, start_date),

    CONSTRAINT job_history_date_ck
        CHECK (end_date > start_date),

    CONSTRAINT job_history_employee_fk
        FOREIGN KEY (employee_id)
        REFERENCES employees(employee_id),

    CONSTRAINT job_history_job_fk
        FOREIGN KEY (job_id)
        REFERENCES jobs(job_id),

    CONSTRAINT job_history_department_fk
        FOREIGN KEY (department_id)
        REFERENCES departments(department_id)
);
