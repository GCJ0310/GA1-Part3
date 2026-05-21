-- ============================================================
-- Task 1: Row Count and Import Validation
-- CodeJudge Raw Database Audit
-- ============================================================

-- 1.1 Row counts for all tables
SELECT 'attendance'         AS table_name, COUNT(*) AS row_count FROM attendance
UNION ALL
SELECT 'batches',                          COUNT(*) FROM batches
UNION ALL
SELECT 'contest_problems',                 COUNT(*) FROM contest_problems
UNION ALL
SELECT 'contests',                         COUNT(*) FROM contests
UNION ALL
SELECT 'courses',                          COUNT(*) FROM courses
UNION ALL
SELECT 'enrollments',                      COUNT(*) FROM enrollments
UNION ALL
SELECT 'operation_requests',               COUNT(*) FROM operation_requests
UNION ALL
SELECT 'plagiarism_flags',                 COUNT(*) FROM plagiarism_flags
UNION ALL
SELECT 'problems',                         COUNT(*) FROM problems
UNION ALL
SELECT 'raw_student_import',               COUNT(*) FROM raw_student_import
UNION ALL
SELECT 'regrade_requests',                 COUNT(*) FROM regrade_requests
UNION ALL
SELECT 'sessions',                         COUNT(*) FROM sessions
UNION ALL
SELECT 'students',                         COUNT(*) FROM students
UNION ALL
SELECT 'submissions',                      COUNT(*) FROM submissions
UNION ALL
SELECT 'test_cases',                       COUNT(*) FROM test_cases
UNION ALL
SELECT 'test_results',                     COUNT(*) FROM test_results;

-- 1.2 Distinct primary key counts (should equal row counts)
SELECT 'attendance'        AS table_name, COUNT(DISTINCT attendance_id)   AS distinct_pk FROM attendance
UNION ALL
SELECT 'batches',                         COUNT(DISTINCT batch_id)         FROM batches
UNION ALL
SELECT 'contests',                        COUNT(DISTINCT contest_id)       FROM contests
UNION ALL
SELECT 'courses',                         COUNT(DISTINCT course_id)        FROM courses
UNION ALL
SELECT 'enrollments',                     COUNT(DISTINCT enrollment_id)    FROM enrollments
UNION ALL
SELECT 'operation_requests',              COUNT(DISTINCT operation_id)     FROM operation_requests
UNION ALL
SELECT 'plagiarism_flags',                COUNT(DISTINCT flag_id)          FROM plagiarism_flags
UNION ALL
SELECT 'problems',                        COUNT(DISTINCT problem_id)       FROM problems
UNION ALL
SELECT 'raw_student_import',              COUNT(DISTINCT raw_row_id)       FROM raw_student_import
UNION ALL
SELECT 'regrade_requests',                COUNT(DISTINCT request_id)       FROM regrade_requests
UNION ALL
SELECT 'sessions',                        COUNT(DISTINCT session_id)       FROM sessions
UNION ALL
SELECT 'students',                        COUNT(DISTINCT student_id)       FROM students
UNION ALL
SELECT 'submissions',                     COUNT(DISTINCT submission_id)    FROM submissions
UNION ALL
SELECT 'test_cases',                      COUNT(DISTINCT test_case_id)     FROM test_cases
UNION ALL
SELECT 'test_results',                    COUNT(DISTINCT result_id)        FROM test_results;

-- OBSERVATION: submissions has 2501 rows but only 2500 distinct submission_ids
-- => 1 duplicate submission_id detected (SUB000701)

-- 1.3 NULL or blank values in critical columns
SELECT 'students.email blank/null'       AS check_name, COUNT(*) AS issue_count
  FROM students WHERE email IS NULL OR TRIM(email) = ''
UNION ALL
SELECT 'students.roll_number blank/null',                COUNT(*)
  FROM students WHERE roll_number IS NULL OR TRIM(roll_number) = ''
UNION ALL
SELECT 'students.full_name blank/null',                  COUNT(*)
  FROM students WHERE full_name IS NULL OR TRIM(full_name) = ''
UNION ALL
SELECT 'submissions.student_id blank/null',              COUNT(*)
  FROM submissions WHERE student_id IS NULL OR TRIM(student_id) = ''
UNION ALL
SELECT 'submissions.problem_id blank/null',              COUNT(*)
  FROM submissions WHERE problem_id IS NULL OR TRIM(problem_id) = ''
UNION ALL
SELECT 'enrollments.student_id blank/null',              COUNT(*)
  FROM enrollments WHERE student_id IS NULL OR TRIM(student_id) = ''
UNION ALL
SELECT 'enrollments.course_id blank/null',               COUNT(*)
  FROM enrollments WHERE course_id IS NULL OR TRIM(course_id) = ''
UNION ALL
SELECT 'problems.course_id blank/null',                  COUNT(*)
  FROM problems WHERE course_id IS NULL OR TRIM(course_id) = ''
UNION ALL
SELECT 'raw_student_import.email blank/null',            COUNT(*)
  FROM raw_student_import WHERE email IS NULL OR TRIM(email) = '';

-- FINDINGS SUMMARY (Task 1):
-- * submissions table: 2501 rows vs 2500 distinct PKs => 1 duplicate row
-- * students.email: 1 blank value (S0005)
-- * All other tables: row count equals distinct PK count (clean import)
-- * raw_student_import: 80 rows imported as expected staging entries
