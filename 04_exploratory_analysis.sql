-- Exploratory analysis
USE recruitment_analytics;

-- Overall snapshot
SELECT
    COUNT(*) AS total_applications,
    COUNT(DISTINCT candidate_id) AS unique_candidates,
    COUNT(DISTINCT position_applied_for) AS positions,
    COUNT(DISTINCT application_source) AS application_sources,
    COUNT(DISTINCT recruiter_assigned) AS recruiters,
    MIN(application_date) AS first_application_date,
    MAX(application_date) AS last_application_date
FROM candidates;

-- Position distribution
SELECT
    position_applied_for,
    COUNT(*) AS applications,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM candidates), 2)
        AS application_share_percentage
FROM candidates
GROUP BY position_applied_for
ORDER BY applications DESC;

-- Monthly applications
SELECT
    DATE_FORMAT(application_date, '%Y-%m') AS application_month,
    COUNT(*) AS applications
FROM candidates
GROUP BY DATE_FORMAT(application_date, '%Y-%m')
ORDER BY application_month;

-- Source distribution
SELECT
    application_source,
    COUNT(*) AS applications,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM candidates), 2)
        AS application_share_percentage
FROM candidates
GROUP BY application_source
ORDER BY applications DESC;

-- Source -> shortlist
SELECT
    application_source,
    COUNT(*) AS applications,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    ROUND(SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS shortlisting_rate_percentage
FROM candidates
GROUP BY application_source
ORDER BY shortlisting_rate_percentage DESC;

-- Source -> hire
SELECT
    application_source,
    COUNT(*) AS applications,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidates
GROUP BY application_source
ORDER BY hiring_rate_percentage DESC;

-- Position outcomes
SELECT
    position_applied_for,
    COUNT(*) AS applications,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS shortlisting_rate_percentage,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidates
GROUP BY position_applied_for
ORDER BY applications DESC;

-- Recruiter workload
SELECT
    recruiter_assigned,
    COUNT(*) AS applications,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM candidates), 2)
        AS workload_share_percentage
FROM candidates
GROUP BY recruiter_assigned
ORDER BY applications DESC;

-- Experience distribution
SELECT years_of_experience, COUNT(*) AS candidates
FROM candidates
GROUP BY years_of_experience
ORDER BY years_of_experience;

-- Salary summary
SELECT
    COUNT(*) AS candidates,
    ROUND(AVG(expected_salary_sar), 2) AS average_expected_salary_sar,
    MIN(expected_salary_sar) AS minimum_expected_salary_sar,
    MAX(expected_salary_sar) AS maximum_expected_salary_sar,
    ROUND(STDDEV_POP(expected_salary_sar), 2) AS salary_stddev
FROM candidates;
