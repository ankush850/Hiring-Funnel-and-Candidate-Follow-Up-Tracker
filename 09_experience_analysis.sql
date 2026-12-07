-- Experience analysis
USE recruitment_analytics;

-- Exact experience distribution
SELECT
    years_of_experience,
    COUNT(*) AS candidates,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired
FROM candidates
GROUP BY years_of_experience
ORDER BY years_of_experience;

-- Experience bands
SELECT
    CASE
        WHEN years_of_experience BETWEEN 0 AND 2 THEN '0-2 years'
        WHEN years_of_experience BETWEEN 3 AND 5 THEN '3-5 years'
        WHEN years_of_experience BETWEEN 6 AND 10 THEN '6-10 years'
        WHEN years_of_experience BETWEEN 11 AND 15 THEN '11-15 years'
        WHEN years_of_experience BETWEEN 16 AND 20 THEN '16-20 years'
        WHEN years_of_experience BETWEEN 21 AND 25 THEN '21-25 years'
    END AS experience_band,
    COUNT(*) AS candidates,
    SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END) AS shortlisted,
    SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END) AS hired,
    ROUND(SUM(CASE WHEN nomination = 'Shortlisted' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS shortlisting_rate_percentage,
    ROUND(SUM(CASE WHEN status = 'Hired' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 2) AS hiring_rate_percentage,
    ROUND(AVG(expected_salary_sar), 2) AS average_expected_salary_sar
FROM candidates
GROUP BY experience_band
ORDER BY CASE experience_band
    WHEN '0-2 years' THEN 1
    WHEN '3-5 years' THEN 2
    WHEN '6-10 years' THEN 3
    WHEN '11-15 years' THEN 4
    WHEN '16-20 years' THEN 5
    WHEN '21-25 years' THEN 6
END;

-- Experience vs expected salary
SELECT
    CASE
        WHEN years_of_experience BETWEEN 0 AND 2 THEN '0-2 years'
        WHEN years_of_experience BETWEEN 3 AND 5 THEN '3-5 years'
        WHEN years_of_experience BETWEEN 6 AND 10 THEN '6-10 years'
        WHEN years_of_experience BETWEEN 11 AND 15 THEN '11-15 years'
        WHEN years_of_experience BETWEEN 16 AND 20 THEN '16-20 years'
        WHEN years_of_experience BETWEEN 21 AND 25 THEN '21-25 years'
    END AS experience_band,
    COUNT(*) AS candidates,
    ROUND(AVG(expected_salary_sar), 2) AS average_expected_salary_sar,
    MIN(expected_salary_sar) AS minimum_expected_salary_sar,
    MAX(expected_salary_sar) AS maximum_expected_salary_sar
FROM candidates
GROUP BY experience_band
ORDER BY CASE experience_band
    WHEN '0-2 years' THEN 1
    WHEN '3-5 years' THEN 2
    WHEN '6-10 years' THEN 3
    WHEN '11-15 years' THEN 4
    WHEN '16-20 years' THEN 5
    WHEN '21-25 years' THEN 6
END;

-- Experience band vs hiring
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
