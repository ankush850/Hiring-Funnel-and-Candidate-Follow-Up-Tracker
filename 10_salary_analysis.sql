-- Expected salary analysis
-- Use "expected salary", not actual compensation.
USE recruitment_analytics;

-- Overall salary statistics
SELECT
    COUNT(*) AS candidates,
    ROUND(AVG(expected_salary_sar), 2) AS average_expected_salary_sar,
    MIN(expected_salary_sar) AS minimum_expected_salary_sar,
    MAX(expected_salary_sar) AS maximum_expected_salary_sar,
    ROUND(STDDEV_POP(expected_salary_sar), 2) AS salary_stddev
FROM candidates;

-- Expected salary by position
SELECT
    position_applied_for,
    COUNT(*) AS candidates,
    ROUND(AVG(expected_salary_sar), 2) AS average_expected_salary_sar,
    MIN(expected_salary_sar) AS minimum_expected_salary_sar,
    MAX(expected_salary_sar) AS maximum_expected_salary_sar
FROM candidates
GROUP BY position_applied_for
ORDER BY average_expected_salary_sar DESC;

-- Hired vs not hired
SELECT
    CASE WHEN status = 'Hired' THEN 'Hired' ELSE 'Not Hired' END AS hiring_group,
    COUNT(*) AS candidates,
    ROUND(AVG(expected_salary_sar), 2) AS average_expected_salary_sar,
    MIN(expected_salary_sar) AS minimum_expected_salary_sar,
    MAX(expected_salary_sar) AS maximum_expected_salary_sar
FROM candidates
GROUP BY hiring_group;

-- Salary bands
SELECT
    CASE
        WHEN expected_salary_sar < 5000 THEN 'Below 5K'
        WHEN expected_salary_sar < 10000 THEN '5K-10K'
        WHEN expected_salary_sar < 15000 THEN '10K-15K'
        WHEN expected_salary_sar < 20000 THEN '15K-20K'
        ELSE '20K+'
    END AS salary_band,
    COUNT(*) AS candidates,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage,
    ROUND(AVG(expected_salary_sar), 2) AS average_expected_salary_sar
FROM candidates
GROUP BY salary_band
ORDER BY CASE salary_band
    WHEN 'Below 5K' THEN 1
    WHEN '5K-10K' THEN 2
    WHEN '10K-15K' THEN 3
    WHEN '15K-20K' THEN 4
    WHEN '20K+' THEN 5
END;

-- Salary quartiles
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

-- Candidate salary vs position average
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

-- Position-level share 20%+ above average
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

-- Salary deviation group vs hiring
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

-- Experience vs expected salary correlation
SELECT
    ROUND(
        (
            COUNT(*) * SUM(years_of_experience * expected_salary_sar)
            - SUM(years_of_experience) * SUM(expected_salary_sar)
        )
        /
        NULLIF(
            SQRT(
                (COUNT(*) * SUM(years_of_experience * years_of_experience)
                 - POW(SUM(years_of_experience), 2))
                *
                (COUNT(*) * SUM(expected_salary_sar * expected_salary_sar)
                 - POW(SUM(expected_salary_sar), 2))
            ),
            0
        ),
        4
    ) AS experience_salary_correlation
FROM candidates;
