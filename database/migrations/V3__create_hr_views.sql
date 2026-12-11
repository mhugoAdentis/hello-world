
SET search_path TO hr;

-- View 1: Dashboard summary

CREATE OR REPLACE VIEW vw_hr_summary AS
SELECT
    (SELECT COUNT(*) FROM employees) AS total_employees,
    (SELECT COUNT(*) FROM departments) AS total_departments,
    (SELECT COUNT(*) FROM countries) AS total_countries,
    (SELECT COUNT(*) FROM jobs) AS total_jobs,
    (SELECT ROUND(AVG(salary), 2)
       FROM employees) AS average_salary,
    (SELECT SUM(salary)
       FROM employees) AS total_payroll;


-- View 2: Department statistics

CREATE OR REPLACE VIEW vw_department_stats AS
SELECT
    d.department_id,
    d.department_name,
    COUNT(e.employee_id) AS total_employees,
    ROUND(AVG(e.salary), 2) AS average_salary,
    COALESCE(SUM(e.salary), 0) AS total_payroll,
    MIN(e.salary) AS minimum_salary,
    MAX(e.salary) AS maximum_salary
FROM departments d
LEFT JOIN employees e
    ON e.department_id = d.department_id
GROUP BY
    d.department_id,
    d.department_name;


-- View 3: Employee directory

CREATE OR REPLACE VIEW vw_employee_directory AS
SELECT
    e.employee_id,
    e.first_name,
    e.last_name,
    CONCAT_WS(' ', e.first_name, e.last_name) AS full_name,
    e.email,
    e.phone_number,
    e.hire_date,
    j.job_title,
    d.department_name,
    l.city,
    c.country_name,
    r.region_name,
    e.salary,
    e.commission_pct,
    m.employee_id AS manager_id,
    NULLIF(
        CONCAT_WS(' ', m.first_name, m.last_name),
        ''
    ) AS manager_name
FROM employees e
JOIN jobs j
    ON j.job_id = e.job_id
LEFT JOIN departments d
    ON d.department_id = e.department_id
LEFT JOIN locations l
    ON l.location_id = d.location_id
LEFT JOIN countries c
    ON c.country_id = l.country_id
LEFT JOIN regions r
    ON r.region_id = c.region_id
LEFT JOIN employees m
    ON m.employee_id = e.manager_id;


-- View 4: Salary statistics by job

CREATE OR REPLACE VIEW vw_job_stats AS
SELECT
    j.job_id,
    j.job_title,
    COUNT(e.employee_id) AS total_employees,
    ROUND(AVG(e.salary), 2) AS average_salary,
    MIN(e.salary) AS minimum_salary,
    MAX(e.salary) AS maximum_salary,
    j.min_salary AS job_min_salary,
    j.max_salary AS job_max_salary
FROM jobs j
LEFT JOIN employees e
    ON e.job_id = j.job_id
GROUP BY
    j.job_id,
    j.job_title,
    j.min_salary,
    j.max_salary;
