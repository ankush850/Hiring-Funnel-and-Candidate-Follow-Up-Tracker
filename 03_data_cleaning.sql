-- Data cleaning / validation log
-- No automatic DELETE or UPDATE is used.
USE recruitment_analytics;

-- Record and uniqueness validation
SELECT COUNT(*) AS total_records,
       COUNT(DISTINCT candidate_id) AS unique_candidates
FROM candidates;

SELECT candidate_id, COUNT(*) AS duplicate_count
FROM candidates
GROUP BY candidate_id
HAVING COUNT(*) > 1;

-- Date validation
SELECT MIN(application_date) AS earliest_application_date,
       MAX(application_date) AS latest_application_date
FROM candidates;

-- Numeric validation
SELECT candidate_id, age, years_of_experience, expected_salary_sar
FROM candidates
WHERE age < 18
   OR years_of_experience < 0
   OR years_of_experience > age
   OR expected_salary_sar <= 0;

-- Business-rule validation
SELECT
    SUM(CASE
        WHEN nomination = 'Not Shortlisted'
         AND interview_status <> 'Not Scheduled'
        THEN 1 ELSE 0 END) AS not_shortlisted_with_interview_activity,
    SUM(CASE
        WHEN nomination = 'Not Shortlisted'
         AND status IN ('Shortlisted','Interview Scheduled','Interviewed','Offer Extended','Hired')
        THEN 1 ELSE 0 END) AS not_shortlisted_with_later_status,
    SUM(CASE
        WHEN interview_status IN ('Completed - Passed','Completed - Failed')
         AND status IN ('Applied','Under Review','Shortlisted','Interview Scheduled')
        THEN 1 ELSE 0 END) AS completed_interview_with_incompatible_status,
    SUM(CASE
        WHEN status = 'Hired'
         AND interview_status <> 'Completed - Passed'
        THEN 1 ELSE 0 END) AS hired_without_passed_interview
FROM candidates;

-- The validated source data is retained as loaded.
