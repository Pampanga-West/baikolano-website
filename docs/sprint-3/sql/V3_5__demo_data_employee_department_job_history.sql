-- =============================================================================
-- Migration: V3_5__demo_data_employee_department_job_history.sql
-- Sprint 3 Task: [S3-DBA-05] Demo data for employee, department, job, and job history
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Seeds realistic demo records across department, job, employee, and jobhistory:
--     1. Department master records covering active divisions (Marketing, Logistics,
--        Quality Assurance, Research & Dev) plus archived/soft-deleted department.
--     2. Job catalog records covering software development, QA, and marketing roles
--        with active and archived status.
--     3. Employee directory records covering active employees and separated/soft-deleted
--        personnel to validate active/inactive status tabs and employee reporting.
--     4. Job history milestones demonstrating promotions, departmental transfers,
--        and multi-year salary progression timelines.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Demo Departments
-- -----------------------------------------------------------------------------
INSERT INTO public.department (deptcode, deptname, is_deleted, stamp)
VALUES
    ('MKT', 'Marketing', false, 'SEED DEMO 2026-11-30'),
    ('LOG', 'Logistics', false, 'SEED DEMO 2026-11-30'),
    ('QAC', 'Quality Assurance', false, 'SEED DEMO 2026-11-30'),
    ('RND', 'Research & Dev', false, 'SEED DEMO 2026-11-30'),
    ('LEG', 'Archived Legal', true, 'SOFT_DELETED DEMO 2026-11-30')
ON CONFLICT (deptcode) DO UPDATE SET
    deptname = EXCLUDED.deptname,
    is_deleted = EXCLUDED.is_deleted,
    stamp = EXCLUDED.stamp;


-- -----------------------------------------------------------------------------
-- 2. Demo Jobs
-- -----------------------------------------------------------------------------
INSERT INTO public.job (jobcode, jobdesc, is_deleted, stamp)
VALUES
    ('DEV1', 'Junior Developer', false, 'SEED DEMO 2026-11-30'),
    ('DEV2', 'Senior Developer', false, 'SEED DEMO 2026-11-30'),
    ('QA1', 'QA Engineer', false, 'SEED DEMO 2026-11-30'),
    ('MKT1', 'Marketing Lead', false, 'SEED DEMO 2026-11-30'),
    ('ARCH', 'Archived Role', true, 'SOFT_DELETED DEMO 2026-11-30')
ON CONFLICT (jobcode) DO UPDATE SET
    jobdesc = EXCLUDED.jobdesc,
    is_deleted = EXCLUDED.is_deleted,
    stamp = EXCLUDED.stamp;


-- -----------------------------------------------------------------------------
-- 3. Demo Employees
-- -----------------------------------------------------------------------------
INSERT INTO public.employee (empno, lastname, firstname, gender, birthdate, hiredate, sepdate, is_deleted, stamp)
VALUES
    ('E-010', 'Rostova', 'Elena', 'F', '1994-06-18', '2022-03-15', NULL, false, 'SEED DEMO 2026-11-30'),
    ('E-011', 'Mendoza', 'Carlos', 'M', '1992-11-04', '2021-08-01', NULL, false, 'SEED DEMO 2026-11-30'),
    ('E-012', 'Lim', 'Beatrice', 'F', '1996-02-22', '2023-01-10', NULL, false, 'SEED DEMO 2026-11-30'),
    ('E-013', 'Chen', 'David', 'M', '1990-09-14', '2020-05-20', NULL, false, 'SEED DEMO 2026-11-30'),
    ('E-014', 'Al-Mansoor', 'Fatima', 'F', '1993-07-30', '2022-11-01', NULL, false, 'SEED DEMO 2026-11-30'),
    ('E-015', 'Jackson', 'Samuel', 'M', '1988-12-05', '2019-04-12', '2025-12-31', true, 'SOFT_DELETED DEMO 2026-11-30'),
    ('E-016', 'Sterling', 'Victoria', 'F', '1995-04-19', '2024-02-01', NULL, false, 'SEED DEMO 2026-11-30'),
    ('E-017', 'Walsh', 'Brandon', 'M', '1987-10-28', '2018-09-15', '2024-06-30', true, 'SOFT_DELETED DEMO 2026-11-30')
ON CONFLICT (empno) DO UPDATE SET
    lastname = EXCLUDED.lastname,
    firstname = EXCLUDED.firstname,
    gender = EXCLUDED.gender,
    birthdate = EXCLUDED.birthdate,
    hiredate = EXCLUDED.hiredate,
    sepdate = EXCLUDED.sepdate,
    is_deleted = EXCLUDED.is_deleted,
    stamp = EXCLUDED.stamp;


-- -----------------------------------------------------------------------------
-- 4. Demo Job History / Career Progression
-- -----------------------------------------------------------------------------
INSERT INTO public.jobhistory (empno, effdate, jobcode, deptcode, salary, is_deleted, stamp)
VALUES
    -- Elena Rostova: Promoted from Junior Developer to Senior Software Engineer
    ('E-010', '2022-03-15', 'DEV1', 'IT', 65000.00, false, 'SEED DEMO 2026-11-30'),
    ('E-010', '2024-06-01', 'DEV2', 'IT', 95000.00, false, 'SEED DEMO 2026-11-30'),

    -- Carlos Mendoza: Transferred from Sales Branch 1 to Marketing
    ('E-011', '2021-08-01', 'SA1', 'BR1', 48000.00, false, 'SEED DEMO 2026-11-30'),
    ('E-011', '2023-09-01', 'MKT1', 'MKT', 62000.00, false, 'SEED DEMO 2026-11-30'),

    -- Beatrice Lim: QA Career progression & annual increment
    ('E-012', '2023-01-10', 'QA1', 'QAC', 70000.00, false, 'SEED DEMO 2026-11-30'),
    ('E-012', '2025-01-01', 'QA1', 'QAC', 82000.00, false, 'SEED DEMO 2026-11-30'),

    -- David Chen: Logistics supervisor progression
    ('E-013', '2020-05-20', 'CLK2', 'LOG', 50000.00, false, 'SEED DEMO 2026-11-30'),
    ('E-013', '2023-04-01', 'SPVR', 'LOG', 75000.00, false, 'SEED DEMO 2026-11-30'),

    -- Fatima Al-Mansoor: HR Specialist promotion
    ('E-014', '2022-11-01', 'CLK1', 'HRD', 42000.00, false, 'SEED DEMO 2026-11-30'),
    ('E-014', '2024-01-15', 'HRS', 'HRD', 58000.00, false, 'SEED DEMO 2026-11-30'),

    -- Samuel Jackson: Former warehouse supervisor (Separated)
    ('E-015', '2019-04-12', 'WMAN', 'WHS', 40000.00, false, 'SEED DEMO 2026-11-30'),
    ('E-015', '2022-01-01', 'SPVR', 'WHS', 60000.00, false, 'SEED DEMO 2026-11-30'),

    -- Victoria Sterling: Current Accountant in Accounting
    ('E-016', '2024-02-01', 'ACCT', 'ACT', 68000.00, false, 'SEED DEMO 2026-11-30'),

    -- Brandon Walsh: Former Programmer (Separated)
    ('E-017', '2018-09-15', 'PR1', 'IT', 55000.00, false, 'SEED DEMO 2026-11-30'),
    ('E-017', '2021-03-01', 'PR2', 'IT', 78000.00, false, 'SEED DEMO 2026-11-30')
ON CONFLICT (empno, jobcode, effdate) DO UPDATE SET
    deptcode = EXCLUDED.deptcode,
    salary = EXCLUDED.salary,
    is_deleted = EXCLUDED.is_deleted,
    stamp = EXCLUDED.stamp;
