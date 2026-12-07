-- Recruitment funnel analysis
USE recruitment_analytics;

-- Funnel definition:
-- Applications = all candidates
-- Shortlisted = nomination = 'Shortlisted'
-- Interview activity = Scheduled / Passed / Failed / Cancelled
-- Hired = status = 'Hired'

-- Overall funnel
SELECT
    COUNT(*) AS applications,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN interview_status IN
        ('Scheduled','Completed - Passed','Completed - Failed','Cancelled')
        THEN 1 ELSE 0 END) AS interview_activity,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired
FROM candidates;

-- Funnel conversion rates
WITH funnel AS (
    SELECT
        COUNT(*) AS applications,
        SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
        SUM(CASE WHEN interview_status IN
            ('Scheduled','Completed - Passed','Completed - Failed','Cancelled')
            THEN 1 ELSE 0 END) AS interview_activity,
        SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired
    FROM candidates
)
SELECT
    applications, shortlisted, interview_activity, hired,
    ROUND(shortlisted * 100.0 / applications, 2)
        AS application_to_shortlist_percentage,
    ROUND(interview_activity * 100.0 / shortlisted, 2)
        AS shortlist_to_interview_percentage,
    ROUND(hired * 100.0 / interview_activity, 2)
        AS interview_to_hire_percentage,
    ROUND(hired * 100.0 / applications, 2)
        AS overall_application_to_hire_percentage
FROM funnel;

-- Absolute funnel drop-off
WITH funnel AS (
    SELECT
        COUNT(*) AS applications,
        SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
        SUM(CASE WHEN interview_status IN
            ('Scheduled','Completed - Passed','Completed - Failed','Cancelled')
            THEN 1 ELSE 0 END) AS interview_activity,
        SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired
    FROM candidates
)
SELECT
    applications - shortlisted AS application_to_shortlist_drop,
    shortlisted - interview_activity AS shortlist_to_interview_drop,
    interview_activity - hired AS interview_to_hire_drop
FROM funnel;

-- Interview status distribution
SELECT
    interview_status,
    COUNT(*) AS candidates,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM candidates), 2) AS percentage
FROM candidates
GROUP BY interview_status
ORDER BY candidates DESC;

-- Interview status -> hiring
SELECT
    interview_status,
    COUNT(*) AS candidates,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidates
GROUP BY interview_status
ORDER BY candidates DESC;

-- Shortlisted candidates with / without interview activity
SELECT
    CASE
        WHEN interview_status IN
            ('Scheduled','Completed - Passed','Completed - Failed','Cancelled')
            THEN 'Interview Activity'
        ELSE 'No Interview Activity'
    END AS interview_group,
    COUNT(*) AS shortlisted_candidates
FROM candidates
WHERE nomination = 'Shortlisted'
GROUP BY interview_group;

-- Passed interview -> hire
SELECT
    COUNT(*) AS passed_interviews,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    COUNT(*) - SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS not_hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS passed_to_hire_percentage
FROM candidates
WHERE interview_status = 'Completed - Passed';
