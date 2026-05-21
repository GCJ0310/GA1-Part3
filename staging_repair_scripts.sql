-- ============================================================
-- Task 6: Repair Scripts on Staging Tables
-- ============================================================

-- Setup: Create staging copies of affected tables
CREATE TABLE IF NOT EXISTS stg_submissions    AS SELECT * FROM submissions;
CREATE TABLE IF NOT EXISTS stg_students       AS SELECT * FROM students;
CREATE TABLE IF NOT EXISTS stg_enrollments    AS SELECT * FROM enrollments;
CREATE TABLE IF NOT EXISTS stg_attendance     AS SELECT * FROM attendance;
CREATE TABLE IF NOT EXISTS stg_test_results   AS SELECT * FROM test_results;
CREATE TABLE IF NOT EXISTS stg_test_cases     AS SELECT * FROM test_cases;
CREATE TABLE IF NOT EXISTS stg_contest_problems AS SELECT * FROM contest_problems;
CREATE TABLE IF NOT EXISTS stg_problems       AS SELECT * FROM problems;
CREATE TABLE IF NOT EXISTS stg_contests       AS SELECT * FROM contests;
CREATE TABLE IF NOT EXISTS stg_plagiarism_flags AS SELECT * FROM plagiarism_flags;
CREATE TABLE IF NOT EXISTS stg_raw_student_import AS SELECT * FROM raw_student_import;
CREATE TABLE IF NOT EXISTS stg_operation_requests AS SELECT * FROM operation_requests;

-- ============================================================
-- REPAIR 1: Duplicate submission_id SUB000701
-- Issue: Two rows share submission_id='SUB000701' with different student_ids
-- Decision: Keep S0054 (first inserted), remove S0248's row (ambiguous duplicate)
-- ============================================================

-- BEFORE: Confirm the duplicate
SELECT submission_id, student_id, problem_id, submitted_at, status, score
FROM stg_submissions
WHERE submission_id = 'SUB000701';
-- Expected: 2 rows — (SUB000701, S0054, ...) and (SUB000701, S0248, ...)

-- REPAIR: Delete S0248's row (both rows are identical except student_id)
DELETE FROM stg_submissions
WHERE submission_id = 'SUB000701'
  AND student_id = 'S0248';
-- Decision: S0248's entry has no other distinguishing data; flagged for manual re-submission

-- AFTER: Confirm only one row remains
SELECT submission_id, student_id, problem_id, status
FROM stg_submissions
WHERE submission_id = 'SUB000701';
-- Expected: 1 row (S0054)

-- ============================================================
-- REPAIR 2: Negative score in submissions — SUB000056
-- Issue: score=-10 for a Wrong Answer submission (S0148, P0056)
-- Decision: Correct to 0 (minimum valid score)
-- ============================================================

-- BEFORE
SELECT submission_id, student_id, problem_id, score, status
FROM stg_submissions
WHERE submission_id = 'SUB000056';
-- Expected: score=-10

-- REPAIR
UPDATE stg_submissions
SET score = '0'
WHERE submission_id = 'SUB000056'
  AND CAST(score AS REAL) < 0;
-- Decision: Wrong Answer cannot yield negative score; 0 is the floor.

-- AFTER
SELECT submission_id, score, status
FROM stg_submissions
WHERE submission_id = 'SUB000056';
-- Expected: score=0

-- ============================================================
-- REPAIR 3: Score exceeds max_score — SUB000103 (score=999, max=75)
-- Issue: score=999 on P0040 whose max_score=75
-- Decision: Clamp to max_score=75
-- ============================================================

-- BEFORE
SELECT s.submission_id, s.score, p.max_score
FROM stg_submissions s
JOIN problems p ON s.problem_id = p.problem_id
WHERE s.submission_id = 'SUB000103';
-- Expected: score=999, max_score=75

-- REPAIR
UPDATE stg_submissions
SET score = '75'
WHERE submission_id = 'SUB000103';
-- Decision: Score physically cannot exceed the problem maximum; clamped to 75.

-- AFTER
SELECT submission_id, score FROM stg_submissions WHERE submission_id = 'SUB000103';
-- Expected: score=75

-- ============================================================
-- REPAIR 4: Invalid submission status — SUB000208 (status='OK')
-- Issue: 'OK' is not a valid status; score=50 suggests it was accepted
-- Decision: Correct to 'Accepted'
-- ============================================================

-- BEFORE
SELECT submission_id, status, score FROM stg_submissions WHERE submission_id = 'SUB000208';
-- Expected: status='OK'

-- REPAIR
UPDATE stg_submissions
SET status = 'Accepted'
WHERE submission_id = 'SUB000208'
  AND status = 'OK';
-- Decision: 'OK' is semantically equivalent to 'Accepted'; score=50 confirms passing.

-- AFTER
SELECT submission_id, status FROM stg_submissions WHERE submission_id = 'SUB000208';
-- Expected: status='Accepted'

-- ============================================================
-- REPAIR 5: Negative runtime_ms — SUB000303 (runtime_ms=-50)
-- Issue: runtime_ms=-50 is physically impossible
-- Decision: Set to NULL (data is missing/corrupt, not measurable)
-- ============================================================

-- BEFORE
SELECT submission_id, runtime_ms, status FROM stg_submissions WHERE submission_id = 'SUB000303';
-- Expected: runtime_ms=-50

-- REPAIR
UPDATE stg_submissions
SET runtime_ms = NULL
WHERE submission_id = 'SUB000303'
  AND CAST(runtime_ms AS REAL) < 0;
-- Decision: Cannot infer the correct runtime; NULL is safer than a wrong value.

-- AFTER
SELECT submission_id, runtime_ms FROM stg_submissions WHERE submission_id = 'SUB000303';
-- Expected: runtime_ms=NULL

-- ============================================================
-- REPAIR 6: Reversed contest times — CT005
-- Issue: start_time=12:00, end_time=11:00 (end before start)
-- Decision: Swap the two timestamps
-- ============================================================

-- BEFORE
SELECT contest_id, contest_title, start_time, end_time FROM stg_contests WHERE contest_id = 'CT005';
-- Expected: start=12:00, end=11:00

-- REPAIR
UPDATE stg_contests
SET start_time = '2025-04-05 11:00:00',
    end_time   = '2025-04-05 12:00:00'
WHERE contest_id = 'CT005';
-- Decision: The values are clearly transposed; 1-hour contest window is consistent with others.

-- AFTER
SELECT contest_id, start_time, end_time FROM stg_contests WHERE contest_id = 'CT005';
-- Expected: start=11:00, end=12:00

-- ============================================================
-- REPAIR 7: Invalid problem difficulty — P0010 ('Very Hard')
-- Issue: difficulty='Very Hard' not in {Easy, Medium, Hard}
-- Decision: Correct to 'Hard' (closest valid category)
-- ============================================================

-- BEFORE
SELECT problem_id, title, difficulty FROM stg_problems WHERE problem_id = 'P0010';
-- Expected: difficulty='Very Hard'

-- REPAIR
UPDATE stg_problems
SET difficulty = 'Hard'
WHERE problem_id = 'P0010'
  AND difficulty = 'Very Hard';
-- Decision: 'Very Hard' is not a supported enum value; 'Hard' is the correct upper bound.

-- AFTER
SELECT problem_id, difficulty FROM stg_problems WHERE problem_id = 'P0010';
-- Expected: difficulty='Hard'

-- ============================================================
-- REPAIR 8: Negative awarded_points in test_results (all on TC00034)
-- Issue: 9 records with awarded_points=-5
-- Decision: Correct all to 0
-- ============================================================

-- BEFORE
SELECT result_id, submission_id, test_case_id, awarded_points
FROM stg_test_results
WHERE CAST(awarded_points AS REAL) < 0;
-- Expected: 9 rows with awarded_points=-5

-- REPAIR
UPDATE stg_test_results
SET awarded_points = '0'
WHERE CAST(awarded_points AS REAL) < 0;
-- Decision: A failed test case awards 0 points, never negative.

-- AFTER
SELECT COUNT(*) AS remaining_negative
FROM stg_test_results
WHERE CAST(awarded_points AS REAL) < 0;
-- Expected: 0

-- ============================================================
-- REPAIR 9: Invalid test_result status 'Skipped' (757 records)
-- Issue: 'Skipped' not in defined enum
-- Decision: Reclassify as 'Failed' (conservative; 'Skipped' yields 0 points)
-- ============================================================

-- BEFORE
SELECT result_status, COUNT(*) FROM stg_test_results
WHERE result_status = 'Skipped' GROUP BY result_status;
-- Expected: Skipped=757

-- REPAIR
UPDATE stg_test_results
SET result_status = 'Failed'
WHERE result_status = 'Skipped';
-- Decision: 'Skipped' test cases did not pass; 'Failed' is the safe, valid equivalent.

-- AFTER
SELECT result_status, COUNT(*) FROM stg_test_results
WHERE result_status IN ('Skipped', 'Failed') GROUP BY result_status;
-- Expected: no 'Skipped' rows

-- ============================================================
-- REPAIR 10: Duplicate attendance — SES0002 + S0177
-- Issue: A000061 and A002352 are exact duplicates
-- Decision: Delete A002352 (higher ID = later, duplicate insert)
-- ============================================================

-- BEFORE
SELECT attendance_id, session_id, student_id, attendance_status, marked_at
FROM stg_attendance
WHERE session_id = 'SES0002' AND student_id = 'S0177';
-- Expected: 2 rows

-- REPAIR
DELETE FROM stg_attendance
WHERE attendance_id = 'A002352';
-- Decision: A000061 was the original record; A002352 is an identical duplicate.

-- AFTER
SELECT COUNT(*) AS count FROM stg_attendance
WHERE session_id = 'SES0002' AND student_id = 'S0177';
-- Expected: 1

-- ============================================================
-- REPAIR 11: Duplicate enrollment — S0001 in C006
-- Issue: E00001 and E00717 are exact duplicates
-- Decision: Delete E00717 (higher ID = later insert)
-- ============================================================

-- BEFORE
SELECT enrollment_id, student_id, course_id, enrolled_on, final_grade
FROM stg_enrollments
WHERE student_id = 'S0001' AND course_id = 'C006';
-- Expected: 2 rows

-- REPAIR
DELETE FROM stg_enrollments
WHERE enrollment_id = 'E00717';
-- Decision: E00001 is the original; E00717 is a duplicate with identical data.

-- AFTER
SELECT COUNT(*) FROM stg_enrollments WHERE student_id='S0001' AND course_id='C006';
-- Expected: 1

-- ============================================================
-- REPAIR 12: Orphaned FK rows — ghost references (S9999, P9999, etc.)
-- Decision: Delete all rows referencing non-existent entities
-- ============================================================

-- BEFORE: Count orphaned submissions
SELECT COUNT(*) FROM stg_submissions WHERE student_id = 'S9999' OR problem_id = 'P9999';

-- REPAIR: Delete submissions referencing ghost student
DELETE FROM stg_submissions WHERE student_id = 'S9999';
-- Deletes: SUB000013

-- REPAIR: Delete submissions referencing ghost problem
DELETE FROM stg_submissions WHERE problem_id = 'P9999';
-- Deletes: SUB000038

-- REPAIR: Delete contest_problems mapping ghost entries
DELETE FROM stg_contest_problems WHERE contest_id = 'CT999';
-- Deletes: (CT999, P0001)
DELETE FROM stg_contest_problems WHERE problem_id = 'P9999';
-- Deletes: (CT001, P9999, 9)

-- REPAIR: Delete duplicate CT001+P0066 from contest_problems
-- Keep one copy by deleting using rowid trick
DELETE FROM stg_contest_problems
WHERE rowid NOT IN (
    SELECT MIN(rowid)
    FROM stg_contest_problems
    GROUP BY contest_id, problem_id
);
-- Removes 1 duplicate (CT001, P0066, 4)

-- REPAIR: Delete orphaned attendance records
DELETE FROM stg_attendance WHERE student_id = 'S9999';
-- Deletes: A000018, A000068, A000104, A000176, A000227 + 1 more
DELETE FROM stg_attendance WHERE session_id = 'SES9999';
-- Deletes: A000032

-- REPAIR: Delete orphaned regrade requests
DELETE FROM stg_regrade_requests WHERE submission_id = 'SUB999999';
-- Deletes: RG0006
DELETE FROM stg_regrade_requests WHERE student_id = 'S9999';
-- Deletes: RG0013

-- REPAIR: Delete orphaned plagiarism flag
DELETE FROM stg_plagiarism_flags WHERE submission_id = 'SUB999999';
-- Deletes: PF0020

-- AFTER: Verify no ghost references remain
SELECT COUNT(*) FROM stg_submissions WHERE student_id='S9999' OR problem_id='P9999';
SELECT COUNT(*) FROM stg_attendance WHERE student_id='S9999' OR session_id='SES9999';
-- Expected: 0 each

-- ============================================================
-- REPAIR 13: Plagiarism similarity_score=125.0 — PF0015
-- Issue: Score exceeds 100% maximum
-- Decision: Cap to 100.0 and flag for re-analysis
-- ============================================================

-- BEFORE
SELECT flag_id, similarity_score FROM stg_plagiarism_flags WHERE flag_id = 'PF0015';
-- Expected: 125.0

-- REPAIR
UPDATE stg_plagiarism_flags
SET similarity_score = '100.0'
WHERE flag_id = 'PF0015'
  AND CAST(similarity_score AS REAL) > 100;
-- Decision: 100 is the logical cap; extremely high similarity (125→100) still warrants 'confirmed' review.

-- AFTER
SELECT flag_id, similarity_score FROM stg_plagiarism_flags WHERE flag_id = 'PF0015';
-- Expected: 100.0

-- ============================================================
-- REPAIR 14: Invalid attendance status — A000046 ('joined')
-- Decision: Correct to 'present'
-- ============================================================

-- BEFORE
SELECT attendance_id, attendance_status FROM stg_attendance WHERE attendance_id = 'A000046';
-- Expected: 'joined'

-- REPAIR
UPDATE stg_attendance
SET attendance_status = 'present'
WHERE attendance_id = 'A000046'
  AND attendance_status = 'joined';
-- Decision: 'joined' semantically means present; no negative implication in correcting.

-- AFTER
SELECT attendance_id, attendance_status FROM stg_attendance WHERE attendance_id = 'A000046';
-- Expected: 'present'

-- ============================================================
-- REPAIR 15: raw_student_import — 'validated' status (36 records)
-- Decision: Remap 'validated' to 'pending' for re-processing
-- ============================================================

-- BEFORE
SELECT import_status, COUNT(*) FROM stg_raw_student_import GROUP BY import_status;

-- REPAIR
UPDATE stg_raw_student_import
SET import_status = 'pending'
WHERE import_status = 'validated';
-- Decision: 'validated' is not a recognized pipeline status; 'pending' sends them through review again.

-- AFTER
SELECT import_status, COUNT(*) FROM stg_raw_student_import GROUP BY import_status;
-- Expected: no 'validated' rows

-- ============================================================
-- MANUAL REVIEW FLAGGED (no auto-repair applied):
-- * S0059: batch_id='B999' — needs admin to identify correct batch
-- * S0077: blank batch_id — needs admin assignment
-- * S0005: blank email — needs institutional records lookup
-- * S0120 / S0121: duplicate roll_number CJ250120 — needs admin to correct one
-- * P0036: course_id='C999' — needs content team to identify correct course
-- * CT008: course_id='C999' — needs admin verification
-- * SES0011: course_id='C999' — needs admin verification
-- * OP0011: executed_at before requested_at — timestamp audit log entry
-- * 6 submissions before enrollment — backdating investigation needed
-- ============================================================
