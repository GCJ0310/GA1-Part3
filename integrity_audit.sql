-- ============================================================
-- Task 2: Primary Key and Uniqueness Audit
-- ============================================================

-- 2.1 Duplicate primary keys in submissions
SELECT submission_id, COUNT(*) AS occurrences
FROM submissions
GROUP BY submission_id
HAVING occurrences > 1;
-- FAIL: SUB000701 appears twice

-- 2.2 Duplicate composite key in contest_problems (contest_id + problem_id)
SELECT contest_id, problem_id, COUNT(*) AS occurrences
FROM contest_problems
GROUP BY contest_id, problem_id
HAVING occurrences > 1;
-- FAIL: CT001 + P0066 appears twice

-- 2.3 Duplicate composite key in enrollments (student_id + course_id)
SELECT student_id, course_id, COUNT(*) AS occurrences
FROM enrollments
GROUP BY student_id, course_id
HAVING occurrences > 1;
-- FAIL: S0001 enrolled in C006 twice (E records conflict)

-- 2.4 Duplicate roll_number in students (should be unique candidate key)
SELECT roll_number, COUNT(*) AS occurrences
FROM students
GROUP BY roll_number
HAVING occurrences > 1;
-- FAIL: CJ250120 assigned to 2 students

-- 2.5 Duplicate composite key in test_cases (problem_id + case_no)
SELECT problem_id, case_no, COUNT(*) AS occurrences
FROM test_cases
GROUP BY problem_id, case_no
HAVING occurrences > 1;
-- FAIL: P0003 case_no=1 appears twice

-- 2.6 Duplicate composite key in test_results (submission_id + test_case_id)
SELECT submission_id, test_case_id, COUNT(*) AS occurrences
FROM test_results
GROUP BY submission_id, test_case_id
HAVING occurrences > 1;
-- FAIL: SUB000025 + TC00195 graded twice

-- 2.7 Duplicate attendance records (session_id + student_id)
SELECT session_id, student_id, COUNT(*) AS occurrences
FROM attendance
GROUP BY session_id, student_id
HAVING occurrences > 1;
-- FAIL: SES0002+S0177 and SES0035+S0001 each appear twice

-- 2.8 Duplicate roll_number in raw_student_import
SELECT roll_number, COUNT(*) AS occurrences
FROM raw_student_import
GROUP BY roll_number
HAVING occurrences > 1;
-- FAIL: CJIMP0011 appears twice in staging table

-- 2.9 Duplicate problem_order within same contest
SELECT contest_id, problem_order, COUNT(*) AS occurrences
FROM contest_problems
GROUP BY contest_id, problem_order
HAVING occurrences > 1;
-- FAIL: CT001 has two problems with problem_order=4

-- 2.10 Confirm clean tables (should return 0 rows each)
SELECT student_id, COUNT(*) AS occurrences FROM students GROUP BY student_id HAVING occurrences > 1;
SELECT email, COUNT(*) AS occurrences FROM students GROUP BY email HAVING occurrences > 1;
SELECT enrollment_id, COUNT(*) AS occurrences FROM enrollments GROUP BY enrollment_id HAVING occurrences > 1;
SELECT session_id, COUNT(*) AS occurrences FROM sessions GROUP BY session_id HAVING occurrences > 1;
SELECT flag_id, COUNT(*) AS occurrences FROM plagiarism_flags GROUP BY flag_id HAVING occurrences > 1;

-- ============================================================
-- Task 3: Foreign Key and Relationship Audit
-- ============================================================

-- 3.1 Students linked to missing/invalid batches
SELECT s.student_id, s.full_name, s.batch_id
FROM students s
LEFT JOIN batches b ON s.batch_id = b.batch_id
WHERE b.batch_id IS NULL;
-- FAIL: S0059 has batch_id='B999' (non-existent), S0077 has blank batch_id

-- 3.2 Enrollments linked to missing students
SELECT e.enrollment_id, e.student_id
FROM enrollments e
LEFT JOIN students s ON e.student_id = s.student_id
WHERE s.student_id IS NULL;
-- FAIL: E00718 references S9999 (ghost student)

-- 3.3 Enrollments linked to missing courses
SELECT e.enrollment_id, e.course_id
FROM enrollments e
LEFT JOIN courses c ON e.course_id = c.course_id
WHERE c.course_id IS NULL;
-- FAIL: E00719 references C999 (non-existent course)

-- 3.4 Problems linked to missing courses
SELECT p.problem_id, p.course_id, p.title
FROM problems p
LEFT JOIN courses c ON p.course_id = c.course_id
WHERE c.course_id IS NULL;
-- FAIL: P0036 references C999

-- 3.5 Test cases linked to missing problems
SELECT tc.test_case_id, tc.problem_id
FROM test_cases tc
LEFT JOIN problems p ON tc.problem_id = p.problem_id
WHERE p.problem_id IS NULL;
-- FAIL: TC00026 references P9999

-- 3.6 Contests linked to missing courses
SELECT ct.contest_id, ct.course_id, ct.contest_title
FROM contests ct
LEFT JOIN courses c ON ct.course_id = c.course_id
WHERE c.course_id IS NULL;
-- FAIL: CT008 references C999

-- 3.7 contest_problems: missing contest references
SELECT cp.contest_id, cp.problem_id
FROM contest_problems cp
LEFT JOIN contests ct ON cp.contest_id = ct.contest_id
WHERE ct.contest_id IS NULL;
-- FAIL: CT999 (ghost contest) has a problem mapped

-- 3.8 contest_problems: missing problem references
SELECT cp.contest_id, cp.problem_id
FROM contest_problems cp
LEFT JOIN problems p ON cp.problem_id = p.problem_id
WHERE p.problem_id IS NULL;
-- FAIL: P9999 mapped to CT001

-- 3.9 Submissions linked to missing students
SELECT s.submission_id, s.student_id
FROM submissions s
LEFT JOIN students st ON s.student_id = st.student_id
WHERE st.student_id IS NULL;
-- FAIL: SUB000013 references S9999

-- 3.10 Submissions linked to missing problems
SELECT s.submission_id, s.problem_id
FROM submissions s
LEFT JOIN problems p ON s.problem_id = p.problem_id
WHERE p.problem_id IS NULL;
-- FAIL: SUB000038 references P9999

-- 3.11 Submissions linked to missing contests (non-empty contest_id only)
SELECT s.submission_id, s.contest_id
FROM submissions s
LEFT JOIN contests c ON s.contest_id = c.contest_id
WHERE s.contest_id IS NOT NULL
  AND TRIM(s.contest_id) != ''
  AND c.contest_id IS NULL;
-- FAIL: SUB000089 references CT999

-- 3.12 Test results linked to missing submissions
SELECT tr.result_id, tr.submission_id
FROM test_results tr
LEFT JOIN submissions s ON tr.submission_id = s.submission_id
WHERE s.submission_id IS NULL;
-- FAIL: R0000012 references SUB999999

-- 3.13 Test results linked to missing test cases
SELECT tr.result_id, tr.test_case_id
FROM test_results tr
LEFT JOIN test_cases tc ON tr.test_case_id = tc.test_case_id
WHERE tc.test_case_id IS NULL;
-- FAIL: R0000025 references TC99999

-- 3.14 Sessions linked to missing courses
SELECT ses.session_id, ses.course_id, ses.session_title
FROM sessions ses
LEFT JOIN courses c ON ses.course_id = c.course_id
WHERE c.course_id IS NULL;
-- FAIL: SES0011 references C999

-- 3.15 Attendance linked to missing sessions
SELECT a.attendance_id, a.session_id
FROM attendance a
LEFT JOIN sessions s ON a.session_id = s.session_id
WHERE s.session_id IS NULL;
-- FAIL: A000032 references SES9999

-- 3.16 Attendance linked to missing students (6 records)
SELECT a.attendance_id, a.student_id
FROM attendance a
LEFT JOIN students s ON a.student_id = s.student_id
WHERE s.student_id IS NULL;
-- FAIL: A000018, A000068, A000104, A000176, A000227, + 1 more reference S9999

-- 3.17 Regrade requests linked to missing submissions
SELECT r.request_id, r.submission_id
FROM regrade_requests r
LEFT JOIN submissions s ON r.submission_id = s.submission_id
WHERE s.submission_id IS NULL;
-- FAIL: RG0006 references SUB999999

-- 3.18 Regrade requests linked to missing students
SELECT r.request_id, r.student_id
FROM regrade_requests r
LEFT JOIN students s ON r.student_id = s.student_id
WHERE s.student_id IS NULL;
-- FAIL: RG0013 references S9999

-- 3.19 Plagiarism flags linked to missing submissions
SELECT pf.flag_id, pf.submission_id
FROM plagiarism_flags pf
LEFT JOIN submissions s ON pf.submission_id = s.submission_id
WHERE s.submission_id IS NULL;
-- FAIL: PF0020 references SUB999999

-- 3.20 Plagiarism flags: matched_submission_id integrity
SELECT pf.flag_id, pf.matched_submission_id
FROM plagiarism_flags pf
LEFT JOIN submissions s ON pf.matched_submission_id = s.submission_id
WHERE s.submission_id IS NULL;
-- PASS: all matched_submission_ids are valid
