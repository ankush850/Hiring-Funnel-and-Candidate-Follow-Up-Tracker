-- Advanced SQL analysis
USE recruitment_analytics;

-- 1. Rank positions by hiring rate
WITH position_metrics AS (
    SELECT
        position_applied_for,
        COUNT(*) AS total_candidates,
        SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
        ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
              * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
    FROM candidates
    GROUP BY position_applied_for
)
SELECT
    position_applied_for,
    total_candidates,
    hired,
    hiring_rate_percentage,
    RANK() OVER (ORDER BY hiring_rate_percentage DESC) AS hiring_rate_rank
FROM position_metrics
WHERE total_candidates >= 10
ORDER BY hiring_rate_rank;

-- 2. Rank sources by hiring rate
WITH source_metrics AS (
    SELECT
        application_source,
        COUNT(*) AS total_candidates,
        SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
        SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
        ROUND(SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END)
              * 100.0 / COUNT(*), 2) AS shortlisting_rate_percentage,
        ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
              * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
    FROM candidates
    GROUP BY application_source
)
SELECT
    application_source,
    total_candidates,
    shortlisted,
    hired,
    shortlisting_rate_percentage,
    hiring_rate_percentage,
    RANK() OVER (ORDER BY hiring_rate_percentage DESC) AS hiring_rate_rank
FROM source_metrics
ORDER BY hiring_rate_rank;

-- 3. Monthly applications with month-over-month change
WITH monthly_applications AS (
    SELECT
        DATE_FORMAT(application_date, '%Y-%m') AS application_month,
        COUNT(*) AS applications
    FROM candidates
    GROUP BY DATE_FORMAT(application_date, '%Y-%m')
),
with_previous AS (
    SELECT
        application_month,
        applications,
        LAG(applications) OVER (ORDER BY application_month)
            AS previous_month_applications
    FROM monthly_applications
)
SELECT
    application_month,
    applications,
    previous_month_applications,
    ROUND(
        (applications - previous_month_applications)
        * 100.0 / NULLIF(previous_month_applications, 0),
        2
    ) AS month_over_month_change_percentage
FROM with_previous
ORDER BY application_month;

-- 4. Source contribution to total hires
SELECT
    application_source,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) * 100.0 /
          (SELECT COUNT(*) FROM candidates WHERE status = 'Hired'), 2)
        AS contribution_to_total_hires_percentage
FROM candidates
GROUP BY application_source
ORDER BY hired DESC;

-- 5. Complete source funnel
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

-- 6. Monthly hiring outcomes
SELECT
    DATE_FORMAT(application_date, '%Y-%m') AS application_month,
    COUNT(*) AS applications,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidates
GROUP BY DATE_FORMAT(application_date, '%Y-%m')
ORDER BY application_month;

-- 7. Largest percentage drop-off by source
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

-- 8. Recruiter workload vs hiring contribution
SELECT
    recruiter_assigned,
    COUNT(*) AS applications,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM candidates), 2)
        AS workload_share_percentage,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) * 100.0 /
          (SELECT COUNT(*) FROM candidates WHERE status = 'Hired'), 2)
        AS hiring_contribution_percentage
FROM candidates
GROUP BY recruiter_assigned
ORDER BY applications DESC;

-- 9. Position hiring rate vs overall
WITH overall AS (
    SELECT SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
           * 100.0 / COUNT(*) AS overall_hiring_rate
    FROM candidates
),
position_metrics AS (
    SELECT
        position_applied_for,
        COUNT(*) AS applications,
        SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
        SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
           * 100.0 / COUNT(*) AS hiring_rate
    FROM candidates
    GROUP BY position_applied_for
)
SELECT
    position_applied_for,
    applications,
    hired,
    ROUND(hiring_rate, 2) AS hiring_rate_percentage,
    ROUND(hiring_rate - overall_hiring_rate, 2)
        AS difference_from_overall_percentage_points
FROM position_metrics
CROSS JOIN overall
ORDER BY hiring_rate DESC;

-- 10. High-volume positions below overall
WITH overall AS (
    SELECT SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
           * 100.0 / COUNT(*) AS overall_hiring_rate
    FROM candidates
)
SELECT
    position_applied_for,
    COUNT(*) AS applications,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*) - overall_hiring_rate, 2)
        AS difference_from_overall_percentage_points
FROM candidates
CROSS JOIN overall
GROUP BY position_applied_for, overall_hiring_rate
HAVING COUNT(*) >= 20
   AND hiring_rate_percentage < overall_hiring_rate
ORDER BY applications DESC;

-- 11. High-volume positions above overall
WITH overall AS (
    SELECT SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
           * 100.0 / COUNT(*) AS overall_hiring_rate
    FROM candidates
)
SELECT
    position_applied_for,
    COUNT(*) AS applications,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*) - overall_hiring_rate, 2)
        AS difference_from_overall_percentage_points
FROM candidates
CROSS JOIN overall
GROUP BY position_applied_for, overall_hiring_rate
HAVING COUNT(*) >= 20
   AND hiring_rate_percentage >= overall_hiring_rate
ORDER BY hiring_rate_percentage DESC;

-- 12. Salary quartiles
WITH salary_quartiles AS (
    SELECT
        expected_salary_sar,
        status,
        NTILE(4) OVER (ORDER BY expected_salary_sar) AS salary_quartile
    FROM candidates
)
SELECT
    salary_quartile,
    COUNT(*) AS candidates,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage,
    MIN(expected_salary_sar) AS minimum_expected_salary_sar,
    MAX(expected_salary_sar) AS maximum_expected_salary_sar
FROM salary_quartiles
GROUP BY salary_quartile
ORDER BY salary_quartile;

-- 13. Experience band vs hiring
WITH experience_bands AS (
    SELECT
        CASE
            WHEN years_of_experience BETWEEN 0 AND 2 THEN '0-2 years'
            WHEN years_of_experience BETWEEN 3 AND 5 THEN '3-5 years'
            WHEN years_of_experience BETWEEN 6 AND 10 THEN '6-10 years'
            WHEN years_of_experience BETWEEN 11 AND 15 THEN '11-15 years'
            WHEN years_of_experience BETWEEN 16 AND 20 THEN '16-20 years'
            WHEN years_of_experience BETWEEN 21 AND 25 THEN '21-25 years'
        END AS experience_band,
        status,
        expected_salary_sar
    FROM candidates
)
SELECT
    experience_band,
    COUNT(*) AS candidates,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage,
    ROUND(AVG(expected_salary_sar), 2) AS average_expected_salary_sar
FROM experience_bands
GROUP BY experience_band
ORDER BY CASE experience_band
    WHEN '0-2 years' THEN 1
    WHEN '3-5 years' THEN 2
    WHEN '6-10 years' THEN 3
    WHEN '11-15 years' THEN 4
    WHEN '16-20 years' THEN 5
    WHEN '21-25 years' THEN 6
END;

-- 14. Source contribution vs hiring rate
SELECT
    application_source,
    COUNT(*) AS applications,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) * 100.0 /
          (SELECT COUNT(*) FROM candidates WHERE status = 'Hired'), 2)
        AS contribution_to_total_hires_percentage
FROM candidates
GROUP BY application_source
ORDER BY hired DESC;

-- 15. Source x position with >=5 applications and >=1 hire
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

-- 16. Candidate expected salary vs position average
WITH candidate_salary_analysis AS (
    SELECT
        candidate_id,
        position_applied_for,
        expected_salary_sar,
        status,
        ROUND(AVG(expected_salary_sar)
              OVER (PARTITION BY position_applied_for), 2)
              AS position_average_salary
    FROM candidates
)
SELECT
    candidate_id,
    position_applied_for,
    expected_salary_sar,
    position_average_salary,
    ROUND((expected_salary_sar - position_average_salary)
          * 100.0 / position_average_salary, 2)
          AS percentage_above_position_average,
    status
FROM candidate_salary_analysis
WHERE expected_salary_sar >= position_average_salary * 1.20
ORDER BY percentage_above_position_average DESC;

-- 17. Position-level share 20%+ above position average
WITH candidate_salary_analysis AS (
    SELECT
        position_applied_for,
        expected_salary_sar,
        AVG(expected_salary_sar)
            OVER (PARTITION BY position_applied_for) AS position_average_salary
    FROM candidates
)
SELECT
    position_applied_for,
    COUNT(*) AS candidates,
    SUM(CASE WHEN expected_salary_sar >= position_average_salary * 1.20
             THEN 1 ELSE 0 END) AS candidates_20pct_above_average,
    ROUND(SUM(CASE WHEN expected_salary_sar >= position_average_salary * 1.20
                   THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)
        AS percentage_20pct_above_average
FROM candidate_salary_analysis
GROUP BY position_applied_for
ORDER BY percentage_20pct_above_average DESC;

-- 18. Salary deviation group vs hiring
WITH candidate_salary_analysis AS (
    SELECT
        expected_salary_sar,
        status,
        AVG(expected_salary_sar)
            OVER (PARTITION BY position_applied_for) AS position_average_salary
    FROM candidates
)
SELECT
    CASE
        WHEN expected_salary_sar >= position_average_salary * 1.20
            THEN '20%+ Above Position Average'
        ELSE 'Within 20%'
    END AS salary_deviation_group,
    COUNT(*) AS candidates,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidate_salary_analysis
GROUP BY salary_deviation_group;

-- 19. Recruiter x source with >=5 applications
SELECT
    recruiter_assigned,
    application_source,
    COUNT(*) AS applications,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidates
GROUP BY recruiter_assigned, application_source
HAVING COUNT(*) >= 5
ORDER BY hiring_rate_percentage DESC, applications DESC;

-- 20. Status distribution
SELECT
    status,
    COUNT(*) AS candidates,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM candidates), 2) AS percentage
FROM candidates
GROUP BY status
ORDER BY candidates DESC;

-- 21. Status vs interview status
SELECT status, interview_status, COUNT(*) AS candidates
FROM candidates
GROUP BY status, interview_status
ORDER BY status, candidates DESC;

-- 22. Final executive KPI snapshot
SELECT
    COUNT(*) AS total_applications,
    COUNT(DISTINCT candidate_id) AS unique_candidates,
    COUNT(DISTINCT position_applied_for) AS positions,
    COUNT(DISTINCT application_source) AS application_sources,
    COUNT(DISTINCT recruiter_assigned) AS recruiters,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN interview_status IN
        ('Scheduled','Completed - Passed','Completed - Failed','Cancelled')
        THEN 1 ELSE 0 END) AS interview_activity,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS overall_hiring_rate_percentage,
    ROUND(AVG(expected_salary_sar), 2) AS average_expected_salary_sar
FROM candidates;
