# Before/After Evidence for Staging Repairs

This document provides query output evidence for each repair applied to staging tables.
All repairs are performed on staging copies — original imported tables are untouched.

---

## Repair 1: Duplicate submission_id `SUB000701`

**BEFORE:**
| submission_id | student_id | problem_id | submitted_at        | status   | score |
|---------------|------------|------------|---------------------|----------|-------|
| SUB000701     | S0054      | P0062      | 2025-02-04 16:28:00 | Accepted | 50    |
| SUB000701     | S0248      | P0062      | 2025-02-04 16:28:00 | Accepted | 50    |

**Action:** `DELETE FROM stg_submissions WHERE submission_id='SUB000701' AND student_id='S0248'`

**AFTER:**
| submission_id | student_id | problem_id | status   | score |
|---------------|------------|------------|----------|-------|
| SUB000701     | S0054      | P0062      | Accepted | 50    |

---

## Repair 2: Negative score — `SUB000056`

**BEFORE:**
| submission_id | student_id | problem_id | score | status       |
|---------------|------------|------------|-------|--------------|
| SUB000056     | S0148      | P0056      | -10   | Wrong Answer |

**Action:** `UPDATE stg_submissions SET score='0' WHERE submission_id='SUB000056'`

**AFTER:**
| submission_id | score | status       |
|---------------|-------|--------------|
| SUB000056     | 0     | Wrong Answer |

---

## Repair 3: Score exceeds max — `SUB000103` (score=999, max=75)

**BEFORE:**
| submission_id | score | max_score (P0040) |
|---------------|-------|-------------------|
| SUB000103     | 999   | 75                |

**Action:** `UPDATE stg_submissions SET score='75' WHERE submission_id='SUB000103'`

**AFTER:**
| submission_id | score | max_score |
|---------------|-------|-----------|
| SUB000103     | 75    | 75        |

---

## Repair 4: Invalid submission status — `SUB000208`

**BEFORE:**
| submission_id | student_id | status | score |
|---------------|------------|--------|-------|
| SUB000208     | S0043      | OK     | 50    |

**Action:** `UPDATE stg_submissions SET status='Accepted' WHERE submission_id='SUB000208'`

**AFTER:**
| submission_id | status   | score |
|---------------|----------|-------|
| SUB000208     | Accepted | 50    |

---

## Repair 5: Negative runtime_ms — `SUB000303`

**BEFORE:**
| submission_id | student_id | runtime_ms | status   |
|---------------|------------|------------|----------|
| SUB000303     | S0052      | -50        | Accepted |

**Action:** `UPDATE stg_submissions SET runtime_ms=NULL WHERE submission_id='SUB000303'`

**AFTER:**
| submission_id | runtime_ms | status   |
|---------------|------------|----------|
| SUB000303     | NULL       | Accepted |

---

## Repair 6: Reversed contest times — `CT005`

**BEFORE:**
| contest_id | contest_title            | start_time          | end_time            |
|------------|--------------------------|---------------------|---------------------|
| CT005      | CS202 Weekly Challenge 5 | 2025-04-05 12:00:00 | 2025-04-05 11:00:00 |

**Action:** Swap start_time and end_time

**AFTER:**
| contest_id | start_time          | end_time            |
|------------|---------------------|---------------------|
| CT005      | 2025-04-05 11:00:00 | 2025-04-05 12:00:00 |

---

## Repair 7: Invalid problem difficulty — `P0010`

**BEFORE:**
| problem_id | title       | difficulty |
|------------|-------------|------------|
| P0010      | Knapsack 10 | Very Hard  |

**Action:** `UPDATE stg_problems SET difficulty='Hard' WHERE problem_id='P0010'`

**AFTER:**
| problem_id | title       | difficulty |
|------------|-------------|------------|
| P0010      | Knapsack 10 | Hard       |

---

## Repair 8: Negative awarded_points in test_results (9 records on TC00034)

**BEFORE (sample):**
| result_id | submission_id | test_case_id | awarded_points |
|-----------|---------------|--------------|----------------|
| R0001037  | SUB000270     | TC00034      | -5             |
| R0002514  | SUB000652     | TC00034      | -5             |
| R0004704  | SUB001215     | TC00034      | -5             |
| R0004709  | SUB001217     | TC00034      | -5             |
| R0005278  | SUB001367     | TC00034      | -5             |
| *(+ 4 more)*  |           |              | -5             |

**Action:** `UPDATE stg_test_results SET awarded_points='0' WHERE CAST(awarded_points AS REAL) < 0`

**AFTER:**
| Metric                       | Before | After |
|------------------------------|--------|-------|
| Rows with awarded_points < 0 | 9      | 0     |

---

## Repair 9: Invalid test_result status 'Skipped' (757 records)

**BEFORE:**
| result_status | count |
|---------------|-------|
| Skipped       | 757   |
| Passed        | 4,811 |
| Failed        | 3,174 |
| Runtime Error | 596   |
| ...           | ...   |

**Action:** `UPDATE stg_test_results SET result_status='Failed' WHERE result_status='Skipped'`

**AFTER:**
| result_status | count |
|---------------|-------|
| Skipped       | 0     |
| Failed        | 3,931 |
| Passed        | 4,811 |
| ...           | ...   |

---

## Repair 10: Duplicate attendance — `SES0002 + S0177`

**BEFORE:**
| attendance_id | session_id | student_id | attendance_status | marked_at           |
|---------------|------------|------------|-------------------|---------------------|
| A000061       | SES0002    | S0177      | present           | 2025-02-15 20:20:00 |
| A002352       | SES0002    | S0177      | present           | 2025-02-15 20:20:00 |

**Action:** `DELETE FROM stg_attendance WHERE attendance_id='A002352'`

**AFTER:**
| attendance_id | session_id | student_id | attendance_status |
|---------------|------------|------------|-------------------|
| A000061       | SES0002    | S0177      | present           |

---

## Repair 11: Duplicate enrollment — `S0001 + C006`

**BEFORE:**
| enrollment_id | student_id | course_id | enrolled_on | final_grade |
|---------------|------------|-----------|-------------|-------------|
| E00001        | S0001      | C006      | 2025-02-18  | C           |
| E00717        | S0001      | C006      | 2025-02-18  | C           |

**Action:** `DELETE FROM stg_enrollments WHERE enrollment_id='E00717'`

**AFTER:**
| enrollment_id | student_id | course_id | final_grade |
|---------------|------------|-----------|-------------|
| E00001        | S0001      | C006      | C           |

---

## Repair 12: Orphaned FK rows deleted

| Record           | Table             | Orphaned FK          | Action  |
|------------------|-------------------|----------------------|---------|
| SUB000013        | submissions       | student_id='S9999'   | Deleted |
| SUB000038        | submissions       | problem_id='P9999'   | Deleted |
| (CT999, P0001)   | contest_problems  | contest_id='CT999'   | Deleted |
| (CT001, P9999)   | contest_problems  | problem_id='P9999'   | Deleted |
| (CT001, P0066) ×2| contest_problems  | duplicate row        | 1 deleted |
| A000018,68,104,  |                   |                      |         |
| 176,227 (+1)     | attendance        | student_id='S9999'   | Deleted |
| A000032          | attendance        | session_id='SES9999' | Deleted |
| RG0006           | regrade_requests  | submission='SUB999999'| Deleted|
| RG0013           | regrade_requests  | student_id='S9999'   | Deleted |
| PF0020           | plagiarism_flags  | submission='SUB999999'| Deleted|

---

## Repair 13: Similarity score out of range — `PF0015`

**BEFORE:**
| flag_id | submission_id | matched_submission_id | similarity_score | flag_status |
|---------|---------------|----------------------|------------------|-------------|
| PF0015  | SUB001161     | SUB000388            | 125.0            | new         |

**Action:** `UPDATE stg_plagiarism_flags SET similarity_score='100.0' WHERE flag_id='PF0015'`

**AFTER:**
| flag_id | similarity_score | flag_status |
|---------|------------------|-------------|
| PF0015  | 100.0            | new         |

---

## Repair 14: Invalid attendance status — `A000046`

**BEFORE:**
| attendance_id | attendance_status |
|---------------|-------------------|
| A000046       | joined            |

**Action:** `UPDATE stg_attendance SET attendance_status='present' WHERE attendance_id='A000046'`

**AFTER:**
| attendance_id | attendance_status |
|---------------|-------------------|
| A000046       | present           |

---

## Repair 15: Invalid import_status 'validated' in raw_student_import (36 records)

**BEFORE:**
| import_status | count |
|---------------|-------|
| new           | 27    |
| rejected      | 17    |
| validated     | 36    |

**Action:** `UPDATE stg_raw_student_import SET import_status='pending' WHERE import_status='validated'`

**AFTER:**
| import_status | count |
|---------------|-------|
| new           | 27    |
| rejected      | 17    |
| pending       | 36    |

---

## Records Flagged for Manual Review (no auto-repair)

| Record  | Issue                              | Reason for Manual Review                        |
|---------|------------------------------------|-------------------------------------------------|
| S0059   | batch_id='B999' (non-existent)     | Cannot infer correct batch without admin records|
| S0077   | blank batch_id                     | Cannot infer correct batch without admin records|
| S0005   | blank email                        | Must look up institutional records              |
| S0120   | duplicate roll_number CJ250120     | Cannot determine which student has the correct number |
| S0121   | duplicate roll_number CJ250120     | Same as above                                   |
| P0036   | course_id='C999'                   | Content team must identify correct course       |
| CT008   | course_id='C999'                   | Admin must identify correct course              |
| SES0011 | course_id='C999'                   | Admin must identify correct course              |
| OP0011  | executed_at before requested_at    | Audit log timestamp — needs human investigation |
| 6 submissions | submitted before enrollment | Could be data entry error or system clock issue |
