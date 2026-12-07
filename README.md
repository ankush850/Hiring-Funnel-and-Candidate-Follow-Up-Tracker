## 📌 Project Overview

This project analyzes a synthetic recruitment pipeline dataset using **MySQL** to understand candidate movement through the hiring process and identify patterns across application sources, positions, recruiters, experience levels, and expected salary bands.

The project focuses on practical SQL-based data analysis, including data quality validation, funnel analysis, conversion metrics, conditional aggregation, CTEs, subqueries, and window functions.

> **Dataset note:** The dataset used in this project is synthetic and is intended for analytics practice. The findings should not be interpreted as representing a real company's recruitment performance.

---

## 🎯 Business Problem

Recruitment teams receive applications from multiple sources and manage candidates across different positions and recruitment stages.

Analyzing this pipeline can help answer questions such as:

- How many applications progress through each recruitment stage?
- What percentage of applications result in a hire?
- How does candidate conversion vary by application source?
- Which positions receive the most applications?
- How do hiring outcomes vary across positions?
- How does recruiter workload differ?
- How do observed hiring rates vary across experience and expected-salary groups?
- Where are the largest candidate drop-offs in the recruitment funnel?

This project uses SQL to transform the raw recruitment data into measurable recruitment KPIs and business-oriented insights.

---

## 📊 Dataset

The dataset contains **350 candidate/application records** and **12 fields** covering:

- Candidate ID
- Application date
- Position applied for
- Application source
- Nationality
- Age
- Years of experience
- Expected salary (SAR)
- Recruitment status
- Nomination/shortlisting outcome
- Interview status
- Recruiter assigned

### Dataset Coverage

| Metric | Value |
|---|---:|
| Total applications | 350 |
| Unique candidates | 350 |
| Positions | 15 |
| Application sources | 8 |
| Recruiters | 7 |
| Shortlisted candidates | 190 |
| Candidates with interview activity | 138 |
| Hired candidates | 35 |
| Overall application-to-hire rate | 10.00% |
| Average expected salary | SAR 11,641.37 |
| Earliest application | 2025-01-02 |
| Latest application | 2026-06-30 |

---

## 🛠️ Tools & Technologies

- **MySQL 8.x**
- **MySQL Workbench**
- SQL
- GitHub

### SQL Concepts Demonstrated

- `SELECT`
- `WHERE`
- `ORDER BY`
- `GROUP BY`
- `HAVING`
- `COUNT`
- `COUNT(DISTINCT)`
- `SUM`
- `AVG`
- `MIN`
- `MAX`
- `CASE WHEN`
- Conditional aggregation
- Date functions
- NULL handling
- Data-quality validation
- Subqueries
- Common Table Expressions (CTEs)
- Window functions
- `RANK()`
- `DENSE_RANK()`
- Percentage and conversion-rate calculations

---

## 🗄️ Database Structure

The project uses the following database:

```text
recruitment_analytics
└── candidates
````

The analysis workflow is:

```text
CSV Dataset
     ↓
MySQL
     ↓
Raw Data Validation
     ↓
Data Cleaning / Validation
     ↓
Exploratory Analysis
     ↓
Recruitment Funnel Analysis
     ↓
Source / Position / Recruiter Analysis
     ↓
Experience / Salary Analysis
     ↓
Advanced SQL Analysis
     ↓
Business Insights
```

---

## 🔍 Data Quality & Validation

Before performing the analysis, the dataset was checked for:

* Duplicate candidate IDs
* Missing values
* Invalid dates
* Invalid age values
* Invalid experience values
* Invalid salary values
* Unexpected categorical values
* Status consistency
* Nomination/shortlisting consistency
* Interview-status consistency
* Recruitment pipeline logic

The raw dataset contained **350 records with 350 unique candidate IDs** and no duplicate candidate records.

The project also validates relationships between:

```text
Nomination
     ↓
Interview Status
     ↓
Recruitment Status
```

This was important because the recruitment fields do not represent a single perfectly sequential status column.

---

# 📈 Recruitment Funnel Analysis

The core analysis follows the recruitment stages supported by the dataset:

```text
Applications
      ↓
Shortlisted
      ↓
Interview Activity
      ↓
Hired
```

### Funnel KPIs

| Stage              | Candidates |                   Rate |
| ------------------ | ---------: | ---------------------: |
| Applications       |        350 |                100.00% |
| Shortlisted        |        190 |                 54.29% |
| Interview activity |        138 | 39.43% of applications |
| Hired              |         35 | 10.00% of applications |

### Stage Conversion

* Application → Shortlisted: **54.29%**
* Shortlisted → Interview activity: **72.63%**
* Interview activity → Hired: **25.36%**
* Application → Hired: **10.00%**

The largest absolute drop in the funnel occurs between interview activity and hiring, where **103 candidates do not progress to a hire**.

> Funnel stages were defined using the actual fields available in the dataset rather than creating unsupported recruitment stages.

---

# 🌐 Application Source Analysis

The dataset contains eight application sources.

| Source             | Applications |
| ------------------ | -----------: |
| LinkedIn           |          103 |
| Company Website    |           59 |
| Referral           |           55 |
| Job Fair           |           37 |
| Indeed             |           37 |
| Recruitment Agency |           36 |
| Bayt.com           |           13 |
| Walk-in            |           10 |

The analysis compares sources using both **volume and conversion metrics** rather than relying only on application count.

For example:

* LinkedIn generated the largest number of applications and recorded **10 hires**.
* Job Fair recorded **8 hires from 37 applications**, an observed application-to-hire rate of **21.62%**.

This illustrates that application volume and conversion rate can provide different views of recruitment activity.

---

# 💼 Position Analysis

The dataset contains 15 positions.

| Position                        | Applications |
| ------------------------------- | -----------: |
| Software Engineer               |           48 |
| Customer Service Representative |           44 |
| Sales Executive                 |           40 |
| Project Manager                 |           29 |
| Marketing Coordinator           |           26 |
| Data Analyst                    |           24 |
| Accountant                      |           23 |
| Graphic Designer                |           21 |
| HR Specialist                   |           18 |
| Operations Supervisor           |           16 |
| Business Development Manager    |           16 |
| Warehouse Supervisor            |           14 |
| Network Engineer                |           11 |
| Executive Assistant             |           10 |
| Content Writer                  |           10 |

Observed application-to-hire rates vary across positions.

Examples from the analysis include:

* Marketing Coordinator: **19.23%**
* Graphic Designer: **19.05%**
* Customer Service Representative: **13.64%**
* Software Engineer: **6.25%**
* Sales Executive: **5.00%**
* Data Analyst: **0%**

The Data Analyst position received **24 applications with no recorded hires** in this dataset.

This is a descriptive observation about the dataset and should not be interpreted as a general statement about Data Analyst hiring.

---

# 👥 Recruiter Analysis

Seven recruiters are represented in the dataset.

The analysis evaluates recruiter workload and observed outcomes using metrics such as:

* Applications handled
* Shortlisted candidates
* Interview activity
* Hires
* Conversion rates

Application volumes range from **43 to 58 applications per recruiter**.

Observed hires include:

| Recruiter         | Applications | Hires |
| ----------------- | -----------: | ----: |
| Reem Al-Harbi     |           56 |     8 |
| Layla Al-Otaibi   |           43 |     7 |
| Omar Fahad        |           52 |     6 |
| Khalid Ibrahim    |           49 |     5 |
| Maha Al-Ghamdi    |           58 |     3 |
| Yousef Al-Qahtani |           46 |     3 |
| Nourah Saleh      |           46 |     3 |

These figures describe observed workload and outcomes. They should not be interpreted as standalone measures of recruiter effectiveness because candidate mix, positions, and application sources may differ across recruiters.

---

# 📚 Experience Analysis

The project compares observed hiring rates across experience groups.

| Experience Group | Observed Hire Rate |
| ---------------- | -----------------: |
| 0–2 years        |              7.89% |
| 3–5 years        |              8.00% |
| 6–10 years       |             10.59% |
| 11–15 years      |             10.20% |
| 16–20 years      |             15.63% |
| 21–25 years      |             15.00% |

The results show differences in observed hiring rates across experience groups.

These are **descriptive associations**, not evidence that experience causes a higher probability of being hired. The higher-experience groups also contain fewer candidates, so their rates should be interpreted with appropriate caution.

---

# 💰 Expected Salary Analysis

The dataset records **expected salary in SAR**, not actual compensation or final offers.

### Overall

**Average expected salary: SAR 11,641.37**

Observed hiring rates by expected-salary band were:

| Expected Salary Band | Observed Hire Rate |
| -------------------- | -----------------: |
| Below 5K             |             14.81% |
| 5K–10K               |             11.26% |
| 10K–15K              |              4.65% |
| 15K–20K              |             11.36% |
| 20K+                 |             11.90% |

These figures describe patterns in the dataset and do not establish that expected salary itself determines hiring outcomes.

---

# 💡 Key Business Insights

### 1. Overall Recruitment Conversion

The dataset contains **350 applications and 35 recorded hires**, resulting in an overall application-to-hire rate of **10.00%**.

### 2. Funnel Drop-off

The funnel progresses from:

**350 applications → 190 shortlisted → 138 with interview activity → 35 hired**

The largest absolute drop occurs between interview activity and hiring.

### 3. Application Source Differences

Application sources differ in both volume and observed conversion. LinkedIn produced the largest number of applications, while Job Fair had a higher observed application-to-hire rate in this dataset.

### 4. Position-Level Variation

Hiring rates differ substantially across positions. Some positions have relatively high observed conversion rates, while others have no recorded hires in the dataset.

### 5. Recruiter Workload

Recruiter application volumes range from 43 to 58 applications, with different observed numbers of hires.

### 6. Experience Variation

Observed hiring rates vary across experience groups, with higher rates appearing in some of the higher-experience groups.

### 7. Expected Salary Variation

Hiring rates vary across expected-salary bands, highlighting the value of analyzing salary expectations alongside other candidate attributes.

---

# 📌 Recommendations

Based on the observed data, the analysis suggests several areas for further investigation:

1. **Monitor Funnel Drop-off**

   * Track the transition from interview activity to hiring closely because this stage has the largest absolute candidate drop-off.

2. **Evaluate Sources Using Multiple Metrics**

   * Track both application volume and application-to-hire conversion rather than relying on volume alone.

3. **Investigate Position-Level Differences**

   * Review positions with substantially different conversion rates to understand whether differences are associated with candidate supply, requirements, or hiring demand.

4. **Contextualize Recruiter Metrics**

   * Compare recruiter outcomes alongside candidate mix, positions handled, and application sources before drawing performance conclusions.

5. **Monitor Data Quality**

   * Continue validating recruitment-stage fields so that funnel KPIs remain consistent and reliable.

6. **Expand the Dataset**

   * Additional variables such as interview scores, rejection reasons, time-to-hire, offer acceptance, and hiring manager feedback could enable deeper recruitment analysis.

---

---

# ▶️ How to Run the Project

### 1. Install MySQL

Install **MySQL 8.x** and **MySQL Workbench**.

### 2. Create the Database

Run the database setup script:

```sql
CREATE DATABASE recruitment_analytics;
USE recruitment_analytics;
```

### 3. Load the CSV

Import the provided recruitment CSV into the MySQL database.

### 4. Run the SQL Scripts

Execute the scripts in the following order:

```text
01_database_setup.sql
02_data_quality_checks.sql
03_data_cleaning.sql
04_exploratory_analysis.sql
05_funnel_analysis.sql
06_source_analysis.sql
07_position_analysis.sql
08_recruiter_analysis.sql
09_experience_analysis.sql
10_salary_analysis.sql
11_advanced_analysis.sql
```

### 5. Review the Outputs

The SQL scripts produce the metrics and analyses used throughout this README.

---

# ⚠️ Limitations

* The dataset is synthetic and relatively small, with 350 records.
* The data should not be treated as representative of real-world recruitment behavior.
* The dataset does not provide all possible recruitment metrics, such as time-to-hire or offer acceptance rate.
* Expected salary is not the same as actual offered or accepted compensation.
* Recruiter-level differences cannot be interpreted as recruiter performance without controlling for candidate and position mix.
* Observed relationships between experience, salary, sources, and hiring outcomes do not establish causation.
* Some groups contain relatively few observations, so conversion rates should be interpreted cautiously.

---

# 🚀 Future Improvements

With a larger and richer dataset, the project could be extended to include:

* Time-to-hire analysis
* Time spent at each recruitment stage
* Offer acceptance analysis
* Interview score analysis
* Rejection-reason analysis
* Hiring-cost analysis
* Cohort analysis
* Monthly recruitment dashboards
* Recruitment forecasting
* Automated KPI reporting
* Power BI or Tableau dashboard integration

---

# 🧠 What This Project Demonstrates

This project demonstrates the ability to use SQL for an end-to-end analytics workflow:

```text
Raw Dataset
     ↓
Data Quality Validation
     ↓
Data Cleaning
     ↓
Exploratory Analysis
     ↓
KPI Calculation
     ↓
Funnel Analysis
     ↓
Segmentation
     ↓
Advanced SQL
     ↓
Business Insights
```

The project particularly demonstrates practical use of **MySQL, aggregation, conditional logic, CTEs, window functions, conversion-rate calculations, and data-quality validation**.
