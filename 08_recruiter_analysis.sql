-- Recruiter analysis
USE recruitment_analytics;

-- Recruiter workload
SELECT
    recruiter_assigned,
    COUNT(*) AS applications,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM candidates), 2)
        AS workload_share_percentage
FROM candidates
GROUP BY recruiter_assigned
ORDER BY applications DESC;

-- Recruiter outcomes
SELECT
    recruiter_assigned,
    COUNT(*) AS applications,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS shortlisting_rate_percentage,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidates
GROUP BY recruiter_assigned
ORDER BY applications DESC;

-- Recruiter x position
SELECT
    recruiter_assigned,
    position_applied_for,
    COUNT(*) AS applications,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage
FROM candidates
GROUP BY recruiter_assigned, position_applied_for
ORDER BY recruiter_assigned, applications DESC;

-- Recruiter workload vs hiring contribution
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

-- Recruiter x source with at least 5 applications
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
