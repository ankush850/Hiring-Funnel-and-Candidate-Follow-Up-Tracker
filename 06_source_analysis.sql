-- Application source analysis
USE recruitment_analytics;

-- Source volume
SELECT
    application_source,
    COUNT(*) AS applications,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM candidates), 2)
        AS application_share_percentage
FROM candidates
GROUP BY application_source
ORDER BY applications DESC;

-- Complete source funnel
SELECT
    application_source,
    COUNT(*) AS applications,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN interview_status IN
        ('Scheduled','Completed - Passed','Completed - Failed','Cancelled')
        THEN 1 ELSE 0 END) AS interview_activity,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS application_to_shortlist_percentage,
    ROUND(
        SUM(CASE WHEN interview_status IN
            ('Scheduled','Completed - Passed','Completed - Failed','Cancelled')
            THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END), 0), 2
    ) AS shortlist_to_interview_percentage,
    ROUND(
        SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(SUM(CASE WHEN interview_status IN
            ('Scheduled','Completed - Passed','Completed - Failed','Cancelled')
            THEN 1 ELSE 0 END), 0), 2
    ) AS interview_to_hire_percentage,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS application_to_hire_percentage
FROM candidates
GROUP BY application_source
ORDER BY application_to_hire_percentage DESC;

-- Source contribution to total hires
SELECT
    application_source,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) * 100.0 /
          (SELECT COUNT(*) FROM candidates WHERE status = 'Hired'), 2)
        AS contribution_to_total_hires_percentage
FROM candidates
GROUP BY application_source
ORDER BY hired DESC;

-- Source x position, >=5 applications
SELECT
    application_source,
    position_applied_for,
    COUNT(*) AS applications,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS shortlisting_rate_percentage,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidates
GROUP BY application_source, position_applied_for
HAVING COUNT(*) >= 5
ORDER BY hiring_rate_percentage DESC, applications DESC;

-- Source x position, >=5 applications and >=1 hire
SELECT
    application_source,
    position_applied_for,
    COUNT(*) AS applications,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidates
GROUP BY application_source, position_applied_for
HAVING COUNT(*) >= 5
   AND SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) >= 1
ORDER BY hiring_rate_percentage DESC, applications DESC;

-- Largest percentage drop-off stage by source
WITH source_funnel AS (
    SELECT
        application_source,
        COUNT(*) AS applications,
        SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
        SUM(CASE WHEN interview_status IN
            ('Scheduled','Completed - Passed','Completed - Failed','Cancelled')
            THEN 1 ELSE 0 END) AS interview_activity,
        SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired
    FROM candidates
    GROUP BY application_source
),
rates AS (
    SELECT
        application_source,
        ROUND(shortlisted * 100.0 / applications, 2) AS application_to_shortlist,
        ROUND(interview_activity * 100.0 / NULLIF(shortlisted, 0), 2) AS shortlist_to_interview,
        ROUND(hired * 100.0 / NULLIF(interview_activity, 0), 2) AS interview_to_hire
    FROM source_funnel
)
SELECT
    application_source,
    application_to_shortlist,
    shortlist_to_interview,
    interview_to_hire,
    CASE
        WHEN application_to_shortlist <= shortlist_to_interview
         AND application_to_shortlist <= interview_to_hire
            THEN 'Application to Shortlist'
        WHEN shortlist_to_interview <= application_to_shortlist
         AND shortlist_to_interview <= interview_to_hire
            THEN 'Shortlist to Interview'
        ELSE 'Interview to Hire'
    END AS largest_dropoff_stage
FROM rates
ORDER BY application_to_shortlist;
