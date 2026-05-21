# Task 5: Repair Plan

This document provides a structured repair plan for all data integrity issues found during the audit.
For each issue, I specify the action, justification, and at least 8 specific examples with actual IDs.

---

## Category 1: Duplicate Primary Keys

### Issue 1.1 — Duplicate submission_id: `SUB000701`
- **Records:** Two rows both with `SUB000701`, different `student_id`s (`S0054`, `S0248`)
- **Same timestamp, same problem, same score** → likely a system insert error
- **Action:** Delete one row (keep S0054's, flag S0248's for manual re-submission if legitimate)
- **Justification:** A submission_id must uniquely identify one student's attempt. Two different students cannot share one ID.

### Issue 1.2 — Duplicate composite key in `contest_problems`: `CT001 + P0066`
- **Records:** Two identical rows `(CT001, P0066, 4)` — same contest, problem, and order
- **Action:** Delete one duplicate row; keep one
- **Justification:** A problem should be listed in a contest exactly once. Duplicate mapping causes scoring ambiguity.

### Issue 1.3 — Duplicate composite key in `test_cases`: `P0003, case_no=1`
- **Records:** `TC00011` and `TC00330` both represent P0003 case 1 with identical content
- **Action:** Delete `TC00330` (higher ID = later insert, assumed duplicate); keep `TC00011`
- **Justification:** Two test cases with the same case_no for the same problem cause double-grading.

### Issue 1.4 — Duplicate composite key in `test_results`: `SUB000025 + TC00195`
- **Action:** Identify which result was recorded correctly (check timestamps); delete the other
- **Justification:** A submission can only be evaluated against each test case once.

### Issue 1.5 — Duplicate composite key in `enrollments`: `S0001 + C006`
- **Records:** `E00001` (2025-02-18, active, grade C) and `E00717` (2025-02-18, active, grade C)
- **Action:** Delete `E00717` (higher ID = later insert, exact duplicate); keep `E00001`
- **Justification:** A student can only have one enrollment record per course.

### Issue 1.6 — Duplicate composite key in `attendance`: `SES0002 + S0177`
- **Records:** `A000061` and `A002352`, same session, same student, same status, same timestamp
- **Action:** Delete `A002352` (higher ID); keep `A000061`
- **Justification:** A student can only be marked once per session.

### Issue 1.7 — Duplicate composite key in `attendance`: `SES0035 + S0001`
- **Action:** Keep the lower-ID record; delete the duplicate higher-ID record
- **Justification:** Same as above — one attendance entry per student per session.

### Issue 1.8 — Duplicate roll_number: `CJ250120` assigned to `S0120` and `S0121`
- **Records:** `S0120` (Rohan Gupta, B005) and `S0121` (Amit Reddy, B004)
- **Action:** Flag for manual verification — cannot auto-assign correct roll number; move to staging for admin correction
- **Justification:** Roll number is a unique institutional identifier. Two students cannot share it.

### Issue 1.9 — Duplicate roll_number in `raw_student_import`: `CJIMP0011`
- **Action:** Mark one as `rejected` with note "duplicate roll number during import"
- **Justification:** Staging table must resolve duplicates before promoting to `students`.

---

## Category 2: Foreign Key Violations

### Issue 2.1 — `S0059` has `batch_id='B999'` (non-existent)
- **Action:** Move record to staging / flag for manual correction — correct batch must be determined from admission records
- **Justification:** Every student must belong to a valid batch for scheduling and reporting.

### Issue 2.2 — `S0077` (Nisha Chatterjee) has blank `batch_id`
- **Action:** Flag for manual verification to assign correct batch
- **Justification:** Blank FK violates relational integrity; batch is mandatory for a student.

### Issue 2.3 — `E00718` references ghost student `S9999`
- **Action:** Delete `E00718` — `S9999` does not exist in students table
- **Justification:** An enrollment without a valid student is meaningless and causes join failures.

### Issue 2.4 — `E00719` references non-existent course `C999`
- **Action:** Delete `E00719` — `C999` does not exist in courses table
- **Justification:** Enrollment must reference a real course to have academic meaning.

### Issue 2.5 — `P0036` references `course_id='C999'`
- **Action:** Flag for manual verification; ask content team which course this problem belongs to
- **Justification:** A problem without a valid course cannot be assigned or scored.

### Issue 2.6 — `TC00026` references `problem_id='P9999'`
- **Action:** Delete `TC00026` — P9999 does not exist; test case is orphaned
- **Justification:** Test cases with no parent problem can never be used for grading.

### Issue 2.7 — `CT008` references `course_id='C999'`
- **Action:** Flag for manual verification; contest title may hint at the correct course
- **Justification:** A contest not linked to a valid course cannot be associated with students.

### Issue 2.8 — `CT999` in `contest_problems` (ghost contest)
- **Action:** Delete the row mapping `(CT999, P0001)` — CT999 doesn't exist
- **Justification:** Contest-problem mapping with invalid contest_id is unusable.

### Issue 2.9 — `P9999` in `contest_problems` for `CT001`
- **Action:** Delete the row `(CT001, P9999, 9)` — P9999 doesn't exist
- **Justification:** Cannot include a non-existent problem in a contest.

### Issue 2.10 — `SUB000013` references ghost student `S9999`
- **Action:** Delete `SUB000013` — no valid student to attribute this submission to
- **Justification:** Submissions without a valid student_id cannot be graded or tracked.

### Issue 2.11 — `SUB000038` references ghost problem `P9999`
- **Action:** Delete `SUB000038` — cannot grade against a non-existent problem
- **Justification:** Orphaned submissions pollute leaderboards and score aggregations.

### Issue 2.12 — `SUB000089` references ghost contest `CT999`
- **Action:** Correct `contest_id` to NULL or identify correct contest via timestamp matching
- **Justification:** Assigning a submission to a non-existent contest breaks contest rankings.

### Issue 2.13 — `R0000012` in `test_results` references `SUB999999`
- **Action:** Delete `R0000012` — parent submission doesn't exist
- **Justification:** Test results without a parent submission are unattributable orphans.

### Issue 2.14 — `R0000025` in `test_results` references `TC99999`
- **Action:** Delete `R0000025` — test case doesn't exist
- **Justification:** Cannot record a result for a non-existent test case.

### Issue 2.15 — `SES0011` references `course_id='C999'`
- **Action:** Flag for manual verification; session title may reveal correct course
- **Justification:** Sessions not linked to valid courses cannot be used for attendance tracking.

### Issue 2.16 — `A000032` references ghost session `SES9999`
- **Action:** Delete `A000032` — session doesn't exist; attendance record is meaningless
- **Justification:** Attendance cannot be recorded for a session that doesn't exist.

### Issue 2.17 — 6 attendance records reference ghost student `S9999`
- **Records:** A000018, A000068, A000104, A000176, A000227 (+ 1 more)
- **Action:** Delete all — S9999 does not exist in students table
- **Justification:** Attendance for a non-existent student inflates headcounts.

### Issue 2.18 — `RG0006` (regrade request) references `SUB999999`
- **Action:** Delete `RG0006` — no valid submission to regrade
- **Justification:** A regrade request with no valid submission cannot be processed.

### Issue 2.19 — `RG0013` references ghost student `S9999`
- **Action:** Delete `RG0013` — student doesn't exist
- **Justification:** Cannot process a regrade for a non-existent student.

### Issue 2.20 — `PF0020` references `SUB999999`
- **Action:** Delete `PF0020` — submission doesn't exist; plagiarism flag is unresolvable
- **Justification:** Plagiarism detection requires both submissions to exist.

---

## Category 3: Domain / Rule Violations

### Issue 3.1 — `SUB000056` has score=`-10` (negative score)
- **Student:** S0148, Problem: P0056, Status: Wrong Answer
- **Action:** Correct score to `0` — minimum valid score for a wrong answer is 0
- **Justification:** Scores cannot be negative; negative values corrupt leaderboards and grade calculations.

### Issue 3.2 — `SUB000103` has score=`999`, max_score for P0040 is `75`
- **Action:** Correct score to `75` (clamp to max) or flag for manual review
- **Justification:** A score cannot exceed the problem's maximum; likely a data entry error.

### Issue 3.3 — `P0010` has `difficulty='Very Hard'` (invalid enum)
- **Problem:** P0010 "Knapsack 10"
- **Action:** Correct to `'Hard'` (closest valid value) after manual confirmation with content team
- **Justification:** Difficulty must be one of {Easy, Medium, Hard} for consistent filtering and UX.

### Issue 3.4 — `SUB000208` has `status='OK'` (invalid enum)
- **Student:** S0043, Problem: P0043, Score: 50
- **Action:** Correct to `'Accepted'` — 'OK' is non-standard; score=50 and context imply acceptance
- **Justification:** Invalid status breaks submission filtering and statistics.

### Issue 3.5 — 757 `test_results` rows have `result_status='Skipped'`
- **Action:** Correct to `'Failed'` (most conservative valid status) OR define 'Skipped' as a valid status in schema documentation
- **Justification:** 'Skipped' is not in the defined enum; causes inconsistent grading aggregations.

### Issue 3.6 — `A000046` has `attendance_status='joined'` (invalid enum)
- **Action:** Correct to `'present'` — 'joined' semantically means the student was present
- **Justification:** Invalid status breaks attendance statistics and reporting.

### Issue 3.7 — `CT005` has reversed `start_time` and `end_time`
- **Contest:** "CS202 Weekly Challenge 5": start=12:00, end=11:00 (end before start)
- **Action:** Swap the values: set `start_time='2025-04-05 11:00:00'`, `end_time='2025-04-05 12:00:00'`
- **Justification:** A contest cannot end before it begins; this blocks participation logic.

### Issue 3.8 — `OP0011` has `executed_at` (2025-06-11) before `requested_at` (2025-06-12)
- **Action:** Flag for manual review; likely a typo in one of the timestamps — do not auto-correct
- **Justification:** Execution cannot precede the request; this suggests a data entry error in the audit log.

### Issue 3.9 — 6 submissions predate student enrollment date
- **Records:** SUB000641, SUB000782, SUB000921, SUB001322, SUB001489, SUB001596
- **Action:** Flag for manual review — could indicate backdated enrollment records or system clock errors
- **Justification:** A student cannot submit to a course they are not yet enrolled in.

### Issue 3.10 — `S0005` (Ayaan Gupta) has blank email
- **Roll number:** CJ250005
- **Action:** Flag for manual verification — look up institutional records to fill correct email
- **Justification:** Email is mandatory for student communication and account access.

### Issue 3.11 — 9 `test_results` rows have `awarded_points=-5` (all on `TC00034`)
- **Records:** R0001037, R0002514, R0004704, R0004709, R0005278 (+ 4 more)
- **Action:** Correct all to `0` — minimum awarded points for a failed test case is 0
- **Justification:** Negative points would incorrectly penalize students beyond not scoring.

### Issue 3.12 — `PF0015` has `similarity_score=125.0` (exceeds 100%)
- **Submissions:** SUB001161 vs SUB000388
- **Action:** Cap at `100.0` or flag for re-analysis by the plagiarism detection engine
- **Justification:** Similarity scores are percentages; values >100 are mathematically invalid.

### Issue 3.13 — `SUB000303` has `runtime_ms=-50` (negative runtime)
- **Student:** S0052, Status: Accepted, Score: 50
- **Action:** Correct to `NULL` — actual runtime cannot be measured; mark as missing
- **Justification:** Negative runtime is physically impossible; corrupts performance analytics.

### Issue 3.14 — 36 `raw_student_import` rows have `import_status='validated'`
- **Action:** Map `'validated'` to `'pending'` for re-processing, or define it as an accepted alias
- **Justification:** Undefined status values cause import pipelines to skip or misroute records.
