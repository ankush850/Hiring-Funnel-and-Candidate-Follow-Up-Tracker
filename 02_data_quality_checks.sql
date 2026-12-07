-- Data quality checks
USE recruitment_analytics;

-- Duplicate candidate IDs
SELECT candidate_id, COUNT(*) AS duplicate_count
FROM candidates
GROUP BY candidate_id
HAVING COUNT(*) > 1;

-- Table structure
DESCRIBE candidates;

-- Date coverage
SELECT
    MIN(application_date) AS earliest_application_date,
    MAX(application_date) AS latest_application_date,
    COUNT(DISTINCT application_date) AS distinct_application_dates
FROM candidates;

-- Missing values
SELECT
    SUM(candidate_id IS NULL OR candidate_id = '') AS missing_candidate_id,
    SUM(application_date IS NULL) AS missing_application_date,
    SUM(position_applied_for IS NULL OR position_applied_for = '') AS missing_position,
    SUM(application_source IS NULL OR application_source = '') AS missing_source,
    SUM(nationality IS NULL OR nationality = '') AS missing_nationality,
    SUM(age IS NULL) AS missing_age,
    SUM(years_of_experience IS NULL) AS missing_experience,
    SUM(expected_salary_sar IS NULL) AS missing_expected_salary,
    SUM(status IS NULL OR status = '') AS missing_status,
    SUM(nomination IS NULL OR nomination = '') AS missing_nomination,
    SUM(interview_status IS NULL OR interview_status = '') AS missing_interview_status,
    SUM(recruiter_assigned IS NULL OR recruiter_assigned = '') AS missing_recruiter
FROM candidates;

-- Numeric ranges
SELECT
    MIN(age) AS min_age,
    MAX(age) AS max_age,
    MIN(years_of_experience) AS min_experience,
    MAX(years_of_experience) AS max_experience,
    MIN(expected_salary_sar) AS min_expected_salary,
    MAX(expected_salary_sar) AS max_expected_salary
FROM candidates;

-- Invalid numeric records
SELECT candidate_id, age, years_of_experience, expected_salary_sar
FROM candidates
WHERE age < 18
   OR years_of_experience < 0
   OR years_of_experience > age
   OR expected_salary_sar <= 0;

-- Category validation
SELECT nomination, COUNT(*) AS candidate_count
FROM candidates GROUP BY nomination ORDER BY candidate_count DESC;

SELECT interview_status, COUNT(*) AS candidate_count
FROM candidates GROUP BY interview_status ORDER BY candidate_count DESC;

SELECT status, COUNT(*) AS candidate_count
FROM candidates GROUP BY status ORDER BY candidate_count DESC;

SELECT position_applied_for, COUNT(*) AS candidate_count
FROM candidates GROUP BY position_applied_for ORDER BY candidate_count DESC;

SELECT application_source, COUNT(*) AS candidate_count
FROM candidates GROUP BY application_source ORDER BY candidate_count DESC;

SELECT recruiter_assigned, COUNT(*) AS candidate_count
FROM candidates GROUP BY recruiter_assigned ORDER BY candidate_count DESC;

-- Pipeline consistency
SELECT COUNT(*) AS not_shortlisted_with_interview_activity
FROM candidates
WHERE nomination = 'Not Shortlisted'
  AND interview_status <> 'Not Scheduled';

SELECT COUNT(*) AS not_shortlisted_with_later_status
FROM candidates
WHERE nomination = 'Not Shortlisted'
  AND status IN ('Shortlisted','Interview Scheduled','Interviewed','Offer Extended','Hired');

SELECT COUNT(*) AS completed_interview_with_incompatible_status
FROM candidates
WHERE interview_status IN ('Completed - Passed','Completed - Failed')
  AND status IN ('Applied','Under Review','Shortlisted','Interview Scheduled');

SELECT COUNT(*) AS hired_without_passed_interview
FROM candidates
WHERE status = 'Hired'
  AND interview_status <> 'Completed - Passed';

-- Status vs nomination
SELECT nomination, status, COUNT(*) AS candidate_count
FROM candidates
GROUP BY nomination, status
ORDER BY nomination, candidate_count DESC;
