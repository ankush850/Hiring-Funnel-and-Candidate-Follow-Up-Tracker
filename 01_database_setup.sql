-- Candidate Hiring Funnel & Recruitment Analytics
-- MySQL 8.x | Database setup

CREATE DATABASE IF NOT EXISTS recruitment_analytics;
USE recruitment_analytics;

DROP TABLE IF EXISTS candidates;

CREATE TABLE candidates (
    candidate_id VARCHAR(10) PRIMARY KEY,
    application_date DATE,
    position_applied_for VARCHAR(100),
    application_source VARCHAR(100),
    nationality VARCHAR(100),
    age INT,
    years_of_experience INT,
    expected_salary_sar DECIMAL(12,2),
    status VARCHAR(50),
    nomination VARCHAR(50),
    interview_status VARCHAR(50),
    recruiter_assigned VARCHAR(100)
);

-- Import the CSV into `candidates` using MySQL Workbench's
-- Table Data Import Wizard.
