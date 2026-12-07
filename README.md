# Hiring Funnel & Candidate Follow-Up Tracker

A full-stack **Recruitment Analytics, Candidate Follow-Up Tracker, and Machine Learning Prediction** platform built on top of a 350-record synthetic recruitment pipeline dataset (`recruitment-pipeline-tracking _O.csv`) and 11 MySQL analytics scripts.

> **Dataset note:** The dataset used in this project is synthetic and is intended for analytics and ML engineering practice. Findings should not be interpreted as representing a real company's recruitment performance.

---

## Project Overview & How It Works

Originally a MySQL 8.x SQL analytics project (`01_database_setup.sql` through `11_advanced_analysis.sql`), this repository has been expanded into an end-to-end web application:

1. **Data & Persistence Layer (`backend/database.py`)**
   - Uses **SQLite** (`recruitment_analytics.db`) automatically seeded from `recruitment-pipeline-tracking _O.csv` on first startup.
   - Adds a relational **`follow_ups`** table linked to `candidates(candidate_id)` to track recruiter follow-up tasks, priorities, due dates, and completion status.
2. **Backend REST API (`backend/`)**
   - Powered by **FastAPI** and **Pydantic**, exposing endpoints for funnel analytics, candidate CRUD, follow-up tracking, stalled-candidate auto-flagging, and ML inference.
   - Serves the interactive frontend dashboard directly at `http://localhost:8000`.
3. **Machine Learning Pipeline (`ml/`)**
   - Uses **scikit-learn** (`RandomForestClassifier` + `ColumnTransformer` with `OneHotEncoder` and `StandardScaler` + engineered `salary_per_exp_year` feature).
   - Trains two models: **Hire Probability** (`status == 'Hired'`) and **Shortlist Probability** (`nomination == 'Shortlisted'`).
   - Evaluates with stratified 5-fold cross-validation and an 80/20 holdout split, persisting artifacts in `ml/artifacts/`.
4. **Interactive Frontend Dashboard (`frontend/`)**
   - Built with **HTML5, CSS3, Vanilla JS, and Chart.js** across 5 tabs:
     - **Funnel Dashboard**: KPI cards, stage conversion rates, drop-off analysis, source & position charts.
     - **Candidates Pipeline**: Search/filter candidates, add new candidates, inline stage updates, and quick follow-up scheduling.
     - **Follow-Up Tracker (New Feature)**: Manage recruiter tasks, filter by status/priority, mark complete, and **Auto-Flag Stalled Candidates** (shortlisted candidates with no interview scheduled).
     - **ML Predictor & Insights**: Predict shortlist/hire probabilities for any candidate profile, inspect top predictive features, retrain models on live DB data, and view top-scored active candidates.
     - **Recruiters, Experience & Salary**: Workload vs. hire charts, experience/salary band conversion curves, and automated data-quality audit checks.

---

## Project Structure

```text
Hiring Funnel and Candidate Follow-Up Tracker/
├── 01_database_setup.sql ... 11_advanced_analysis.sql   # Original MySQL 8.x analytics scripts
├── recruitment-pipeline-tracking _O.csv                 # 350-record synthetic recruitment dataset
├── backend/
│   ├── config.py                                        # Paths, constants, and valid enum values
│   ├── database.py                                      # SQLite schema, CSV seeding, follow-up seeding
│   ├── schemas.py                                       # Pydantic request/response validation models
│   ├── main.py                                          # FastAPI app + static frontend serving
│   └── routers/
│       ├── analytics.py                                 # Funnel, source, position, recruiter, salary, quality APIs
│       ├── candidates.py                                # Candidate CRUD & filtering APIs
│       ├── followups.py                                 # Follow-Up Tracker & auto-flag APIs
│       └── ml_routes.py                                 # ML predict, metrics, retrain & batch-score APIs
├── ml/
│   ├── train.py                                         # scikit-learn training & evaluation script
│   ├── predict.py                                       # Inference, tiering & batch scoring helpers
│   └── artifacts/                                       # Saved .joblib models and metrics.json
├── frontend/
│   ├── index.html                                       # 5-tab SPA dashboard
│   ├── styles.css                                       # Responsive dark UI theme
│   └── app.js                                           # API integration & Chart.js visualizations
├── tests/
│   ├── test_api.py                                      # FastAPI integration tests
│   └── test_ml.py                                       # ML training & inference unit tests
├── requirements.txt
└── README.md
```

---

## Dataset & Funnel Highlights

| Metric | Value |
|---|---:|
| Total applications | 350 |
| Shortlisted candidates | 190 (54.29%) |
| Candidates with interview activity | 138 (39.43%) |
| Hired candidates | 35 (10.00%) |
| Positions / Sources / Recruiters | 15 / 8 / 7 |
| Average expected salary | SAR 11,641.37 |
| Date range | 2025-01-02 to 2026-06-30 |

**Funnel Stage Conversions:**
- Application → Shortlisted: **54.29%**
- Shortlisted → Interview Activity: **72.63%**
- Interview Activity → Hired: **25.36%** *(largest absolute drop-off: 103 candidates)*
- Overall Application → Hired: **10.00%**

---

## Machine Learning Analysis

The ML pipeline (`ml/train.py`) trains two `RandomForestClassifier` pipelines on candidate attributes (`position_applied_for`, `application_source`, `nationality`, `recruiter_assigned`, `age`, `years_of_experience`, `expected_salary_sar`, and derived `salary_per_exp_year`):

- **Hire Probability Model**: Accuracy **87.14%**, 5-fold CV ROC-AUC **0.5723** (top drivers: `Salary Per Exp Year`, `Expected Salary Sar`, `Age`, `Years Of Experience`, `Application Source Job Fair`).
- **Shortlist Probability Model**: F1-Score **0.5333**, 5-fold CV ROC-AUC **0.5888**.

> Because the dataset is small (350 synthetic rows) and imbalanced (10% hired), ML predictions are designed as **decision-support signals** alongside recruiter judgment.

---

## How to Run

### Option 1: Full-Stack Web App + ML Dashboard (Recommended)

1. **Install dependencies:**
   ```bash
   pip install -r requirements.txt
   ```
2. **(Optional) Retrain ML models:**
   ```bash
   python -m ml.train
   ```
3. **Start the FastAPI server:**
   ```bash
   uvicorn backend.main:app --reload
   ```
4. **Open in browser:**
   - Dashboard: [http://localhost:8000](http://localhost:8000)
   - Interactive API Docs (Swagger): [http://localhost:8000/docs](http://localhost:8000/docs)

### Run Tests

```bash
python -m pytest -v
```

### Option 2: Original MySQL 8.x SQL Workflow

1. Install **MySQL 8.x** and **MySQL Workbench**.
2. Run `01_database_setup.sql` and import `recruitment-pipeline-tracking _O.csv` into `recruitment_analytics.candidates`.
3. Execute `02_data_quality_checks.sql` through `11_advanced_analysis.sql` in sequence.

---

## Key API Endpoints

- `GET /api/health` — Service health check
- `GET /api/analytics/overview` | `/funnel` | `/sources` | `/positions` | `/recruiters` | `/experience` | `/salary` | `/quality`
- `GET /api/candidates` | `POST /api/candidates` | `PATCH /api/candidates/{id}` | `DELETE /api/candidates/{id}`
- `GET /api/followups` | `POST /api/followups` | `PATCH /api/followups/{id}` | `POST /api/followups/auto-flag`
- `GET /api/ml/metrics` | `POST /api/ml/predict` | `POST /api/ml/retrain` | `GET /api/ml/candidate-scores`
