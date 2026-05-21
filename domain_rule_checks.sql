-- ============================================================
-- Task 4: Domain and Rule Validation
-- ============================================================

-- 4.1 Negative scores in submissions
SELECT submission_id, student_id, problem_id, score
FROM submissions
WHERE CAST(score AS REAL) < 0;
-- FAIL: SUB000056 has score=-10

-- 4.2 Score exceeding problem's max_score
SELECT s.submission_id, s.student_id, s.problem_id,
       s.score AS submission_score, p.max_score
FROM submissions s
JOIN problems p ON s.problem_id = p.problem_id
WHERE CAST(s.score AS REAL) > CAST(p.max_score AS REAL);
-- FAIL: SUB000103 scored 999 on P0040 (max_score=75)

-- 4.3 Invalid problem difficulty (must be Easy / Medium / Hard)
SELECT problem_id, title, difficulty
FROM problems
WHERE difficulty NOT IN ('Easy', 'Medium', 'Hard');
-- FAIL: P0010 has difficulty='Very Hard' (not a valid enum value)

-- 4.4 Invalid submission status values
SELECT submission_id, status
FROM submissions
WHERE status NOT IN (
    'Accepted', 'Wrong Answer', 'Runtime Error',
    'Time Limit Exceeded', 'Compilation Error', 'Partial'
);
-- FAIL: SUB000208 has status='OK' (non-standard value)

-- 4.5 Invalid test_result status values
SELECT result_id, submission_id, result_status
FROM test_results
WHERE result_status NOT IN (
    'Passed', 'Failed', 'Runtime Error',
    'Time Limit Exceeded', 'Memory Limit Exceeded'
);
-- FAIL: 757 records have result_status='Skipped' (undefined status)

-- Count breakdown of invalid statuses
SELECT result_status, COUNT(*) AS count
FROM test_results
WHERE result_status NOT IN (
    'Passed', 'Failed', 'Runtime Error',
    'Time Limit Exceeded', 'Memory Limit Exceeded'
)
GROUP BY result_status;

-- 4.6 Invalid attendance status values
SELECT attendance_id, session_id, student_id, attendance_status
FROM attendance
WHERE attendance_status NOT IN ('present', 'absent', 'late');
-- FAIL: A000046 has attendance_status='joined' (invalid)

-- 4.7 Contests where end_time is before or equal to start_time
SELECT contest_id, contest_title, start_time, end_time
FROM contests
WHERE end_time <= start_time;
-- FAIL: CT005 ends at 11:00 but starts at 12:00 (reversed times)

-- 4.8 Operation requests where executed_at is before requested_at
SELECT operation_id, operation_type, requested_at, executed_at
FROM operation_requests
WHERE executed_at IS NOT NULL
  AND TRIM(executed_at) != ''
  AND executed_at < requested_at;
-- FAIL: OP0011 executed on 2025-06-11 but requested on 2025-06-12

-- 4.9 Submissions timestamped before student's enrollment date
SELECT s.submission_id, s.student_id, s.problem_id,
       s.submitted_at, e.enrolled_on, e.course_id
FROM submissions s
JOIN enrollments e ON s.student_id = e.student_id
JOIN problems p ON s.problem_id = p.problem_id AND e.course_id = p.course_id
WHERE s.submitted_at < e.enrolled_on;
-- FAIL: 6 submissions predate enrollment (SUB000641, SUB000782, SUB000921,
--       SUB001322, SUB001489, SUB001596)

-- 4.10 Students with NULL or blank email (mandatory field)
SELECT student_id, full_name, email
FROM students
WHERE email IS NULL OR TRIM(email) = '';
-- FAIL: S0005 has blank email

-- 4.11 Negative awarded_points in test_results
SELECT result_id, submission_id, test_case_id, awarded_points
FROM test_results
WHERE CAST(awarded_points AS REAL) < 0;
-- FAIL: 9 records with awarded_points=-5

-- 4.12 Plagiarism similarity_score out of valid range [0, 100]
SELECT flag_id, submission_id, similarity_score
FROM plagiarism_flags
WHERE CAST(similarity_score AS REAL) < 0
   OR CAST(similarity_score AS REAL) > 100;
-- FAIL: PF0015 has similarity_score=125.0 (exceeds maximum of 100)

-- 4.13 Negative runtime_ms in submissions
SELECT submission_id, student_id, runtime_ms
FROM submissions
WHERE CAST(runtime_ms AS REAL) < 0;
-- FAIL: SUB000303 has runtime_ms=-50

-- 4.14 Invalid import_status in raw_student_import
-- Valid statuses: 'new', 'imported', 'rejected', 'pending'
SELECT raw_row_id, roll_number, import_status
FROM raw_student_import
WHERE import_status NOT IN ('new', 'imported', 'rejected', 'pending');
-- FAIL: 36 records have import_status='validated' (undefined status)

SELECT import_status, COUNT(*) AS count
FROM raw_student_import
GROUP BY import_status
ORDER BY count DESC;

-- 4.15 S0077 has blank batch_id (mandatory relational field)
SELECT student_id, full_name, batch_id
FROM students
WHERE batch_id IS NULL OR TRIM(batch_id) = '';
-- FAIL: S0077 has empty batch_id

-- ============================================================
-- DOMAIN VALIDATION SUMMARY
-- ============================================================
-- Issue                                     | Count | Severity
-- ------------------------------------------|-------|----------
-- test_results 'Skipped' status             |   757 | HIGH
-- raw_student_import 'validated' status     |    36 | MEDIUM
-- test_results negative awarded_points      |     9 | HIGH
-- submissions before enrollment date        |     6 | HIGH
-- students blank email                      |     1 | MEDIUM
-- submission score > max_score              |     1 | HIGH
-- submission negative score                 |     1 | HIGH
-- submission negative runtime_ms            |     1 | MEDIUM
-- invalid submission status 'OK'            |     1 | MEDIUM
-- invalid problem difficulty 'Very Hard'    |     1 | LOW
-- invalid attendance status 'joined'        |     1 | LOW
-- contest reversed start/end times          |     1 | HIGH
-- operation executed before requested       |     1 | MEDIUM
-- similarity_score=125 out of range         |     1 | MEDIUM
