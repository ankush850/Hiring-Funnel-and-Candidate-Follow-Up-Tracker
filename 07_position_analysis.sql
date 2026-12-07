-- Position analysis
USE recruitment_analytics;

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

-- Rank positions with at least 10 applications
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

-- Position hiring rate vs overall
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

-- High-volume positions below overall rate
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

-- High-volume positions above overall rate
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
