# CodeJudge Data Integrity Audit — Part 3

## Overview

This repository contains the complete data integrity audit, debugging analysis, and repair plan for the `codejudge_raw.db` SQLite database — a simulated online coding judge platform used across college courses.

The audit was conducted as part of **Q4 Part 3** and covers 16 tables, 2,501 submissions, 320 students, and 9,673 test results.

---

## Repository Structure

```
codejudge_audit/
│
├── README.md                    ← This file
├── import_validation.sql        ← Task 1: Row counts, NULL checks, import validation
├── integrity_audit.sql          ← Tasks 2 & 3: PK uniqueness + FK relationship audit
├── domain_rule_checks.sql       ← Task 4: Domain and business rule validation
├── repair_plan.md               ← Task 5: Detailed repair plan (14 categories, 30+ issues)
├── staging_repair_scripts.sql   ← Task 6: Safe staging repair scripts with before/after queries
└── before_after_evidence.md     ← Task 6: Evidence table for each repair applied
```

---

## Database Summary

| Table               | Rows  | Key Finding                              |
|---------------------|-------|------------------------------------------|
| students            | 320   | 1 blank email, 1 duplicate roll_number   |
| submissions         | 2,501 | 1 duplicate PK, negative score, bad status |
| test_results        | 9,673 | 757 'Skipped' statuses, 9 negative points|
| enrollments         | 719   | 1 ghost student, 1 ghost course, 1 dupe  |
| attendance          | 2,352 | 2 duplicate entries, 6 ghost students    |
| contest_problems    | 63    | 1 duplicate row, 2 ghost references      |
| raw_student_import  | 80    | 36 records with invalid 'validated' status |
| plagiarism_flags    | 60    | 1 similarity_score > 100                 |
| contests            | 12    | 1 reversed start/end time                |
| problems            | 67    | 1 invalid difficulty value               |

---

## Issues Found by Category

### Task 1 — Import Validation
- `submissions`: 2501 rows but only 2500 distinct PKs → 1 duplicate submission_id (`SUB000701`)
- `students.email`: 1 blank value (`S0005`)
- All other 14 tables: row count matches distinct PK count

### Task 2 — Primary Key & Uniqueness Audit
| Check | Result |
|-------|--------|
| submissions.submission_id | SUB000701 duplicated |
| contest_problems (contest+problem) | CT001+P0066 duplicated |
| enrollments (student+course) | S0001+C006 duplicated |
| students.roll_number | CJ250120 shared by S0120 and S0121 |
| test_cases (problem+case_no) | P0003 case 1 duplicated |
| test_results (submission+test_case) | SUB000025+TC00195 duplicated |
| attendance (session+student) | 2 duplicate entries |
| raw_student_import.roll_number | CJIMP0011 duplicated |

### Task 3 — Foreign Key & Relationship Audit
- **20 FK checks performed, 19 failed**
- Ghost references: `S9999`, `P9999`, `C999`, `CT999`, `SES9999`, `SUB999999`, `TC99999`, `B999`
- Worst affected: `attendance` (6 records referencing ghost student S9999)
- Only `plagiarism_flags.matched_submission_id` passed

### Task 4 — Domain & Rule Validation
- **16 rule checks performed, 14 failed**
- Highest impact: 757 `test_results` with status `'Skipped'` (undefined)
- 36 `raw_student_import` rows with status `'validated'` (undefined)
- Individual violations: negative score, score>max, negative runtime, impossible similarity score, reversed contest times, pre-enrollment submissions (6), and more

---

## Repair Strategy

| Action Type              | Count | Examples |
|--------------------------|-------|---------|
| DELETE (orphaned FK)     | ~15   | SUB000013, RG0006, PF0020, A000032 |
| DELETE (duplicate)       | ~10   | E00717, A002352, 1× contest_problem row |
| UPDATE (value correction)| ~800+ | score, status, difficulty, awarded_points |
| NULL (unmeasurable data) | 1     | SUB000303 runtime_ms |
| Manual Review            | 9+    | S0059, S0077, S0005, roll_number conflict |

**15 staging repairs applied** — see `staging_repair_scripts.sql` and `before_after_evidence.md`.

---

## How to Run

```bash
# Open the database
sqlite3 codejudge_raw.db

# Run import validation
.read import_validation.sql

# Run integrity audit
.read integrity_audit.sql

# Run domain checks
.read domain_rule_checks.sql

# Apply staging repairs (safe — does not modify original tables)
.read staging_repair_scripts.sql
```

> **Important:** `staging_repair_scripts.sql` creates `stg_*` copies of affected tables and operates only on those. The original imported tables are never modified.

---

## Key Design Decisions

1. **Staging approach**: All repairs use `stg_*` copies. Original data is preserved.
2. **Conservative NULL over wrong value**: Where the correct value is unknown (e.g., runtime_ms=-50), we set NULL rather than guess.
3. **Manual flags over auto-repair**: Issues like blank email or duplicate roll numbers require human verification — we flag, not fix.
4. **'Skipped' → 'Failed'**: The safest valid equivalent for 757 test results with undefined status.
5. **Delete orphans**: Rows referencing non-existent entities (S9999, P9999, etc.) are deleted — they cannot be repaired without external information.
