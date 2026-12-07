"""Train Hire Probability and Shortlist Probability models using scikit-learn."""

import json
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List

import joblib
import numpy as np
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import (
    accuracy_score,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
    roc_auc_score,
)
from sklearn.model_selection import StratifiedKFold, cross_val_score, train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

from backend.config import (
    ARTIFACTS_DIR,
    CSV_PATH,
    DB_PATH,
    HIRE_MODEL_PATH,
    METRICS_PATH,
    SHORTLIST_MODEL_PATH,
)

CATEGORICAL_FEATURES = [
    "position_applied_for",
    "application_source",
    "nationality",
    "recruiter_assigned",
]
NUMERIC_FEATURES = [
    "age",
    "years_of_experience",
    "expected_salary_sar",
    "salary_per_exp_year",
]


def load_training_dataframe(
    db_path: Path = DB_PATH, csv_path: Path = CSV_PATH
) -> pd.DataFrame:
    """Load candidate records from SQLite if available, otherwise from CSV."""
    if db_path.exists():
        conn = sqlite3.connect(str(db_path))
        try:
            df = pd.read_sql_query("SELECT * FROM candidates;", conn)
            if len(df) >= 20:
                return df
        except Exception:
            pass
        finally:
            conn.close()
    return pd.read_csv(csv_path)


def add_engineered_features(df: pd.DataFrame) -> pd.DataFrame:
    """Add domain-specific derived features without mutating caller DataFrame."""
    out = df.copy()
    out["age"] = pd.to_numeric(out["age"], errors="coerce").fillna(30)
    out["years_of_experience"] = pd.to_numeric(
        out["years_of_experience"], errors="coerce"
    ).fillna(0)
    out["expected_salary_sar"] = pd.to_numeric(
        out["expected_salary_sar"], errors="coerce"
    ).fillna(10000)
    out["salary_per_exp_year"] = out["expected_salary_sar"] / (
        out["years_of_experience"] + 1.0
    )
    return out


def _build_pipeline() -> Pipeline:
    preprocessor = ColumnTransformer(
        transformers=[
            (
                "cat",
                OneHotEncoder(handle_unknown="ignore", sparse_output=False),
                CATEGORICAL_FEATURES,
            ),
            ("num", StandardScaler(), NUMERIC_FEATURES),
        ]
    )
    clf = RandomForestClassifier(
        n_estimators=200,
        max_depth=8,
        min_samples_leaf=3,
        class_weight="balanced",
        random_state=42,
    )
    return Pipeline(steps=[("preprocessor", preprocessor), ("classifier", clf)])


def _evaluate_model(
    X: pd.DataFrame, y: pd.Series, model_name: str
) -> tuple[Pipeline, Dict[str, Any]]:
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )

    eval_pipe = _build_pipeline()
    eval_pipe.fit(X_train, y_train)

    y_pred = eval_pipe.predict(X_test)
    y_prob = eval_pipe.predict_proba(X_test)[:, 1]

    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
    cv_auc = cross_val_score(_build_pipeline(), X, y, cv=cv, scoring="roc_auc")

    # Fit final production model on all available records
    full_pipe = _build_pipeline()
    full_pipe.fit(X, y)

    feature_names = full_pipe.named_steps["preprocessor"].get_feature_names_out()
    importances = full_pipe.named_steps["classifier"].feature_importances_
    top_features: List[Dict[str, Any]] = []
    for name, imp in sorted(
        zip(feature_names, importances), key=lambda item: item[1], reverse=True
    )[:12]:
        clean_name = (
            name.replace("cat__", "")
            .replace("num__", "")
            .replace("_", " ")
            .title()
        )
        top_features.append({"feature": clean_name, "importance": round(float(imp), 4)})

    metrics = {
        "model_name": model_name,
        "dataset_size": int(len(X)),
        "positive_rate": round(float(y.mean()), 4),
        "accuracy": round(float(accuracy_score(y_test, y_pred)), 4),
        "precision": round(float(precision_score(y_test, y_pred, zero_division=0)), 4),
        "recall": round(float(recall_score(y_test, y_pred, zero_division=0)), 4),
        "f1_score": round(float(f1_score(y_test, y_pred, zero_division=0)), 4),
        "roc_auc": round(float(roc_auc_score(y_test, y_prob)), 4),
        "cv_roc_auc_mean": round(float(np.mean(cv_auc)), 4),
        "cv_roc_auc_std": round(float(np.std(cv_auc)), 4),
        "confusion_matrix": confusion_matrix(y_test, y_pred).tolist(),
        "top_features": top_features,
    }
    return full_pipe, metrics


def train_models(
    db_path: Path = DB_PATH,
    csv_path: Path = CSV_PATH,
    artifacts_dir: Path = ARTIFACTS_DIR,
) -> Dict[str, Any]:
    """Train both hire and shortlist models and persist artifacts + metrics."""
    artifacts_dir.mkdir(parents=True, exist_ok=True)
    raw_df = load_training_dataframe(db_path=db_path, csv_path=csv_path)
    df = add_engineered_features(raw_df)

    feature_cols = CATEGORICAL_FEATURES + NUMERIC_FEATURES
    X = df[feature_cols]
    y_hire = (df["status"] == "Hired").astype(int)
    y_shortlist = (df["nomination"] == "Shortlisted").astype(int)

    hire_pipe, hire_metrics = _evaluate_model(X, y_hire, "Hire Probability (RandomForest)")
    shortlist_pipe, shortlist_metrics = _evaluate_model(
        X, y_shortlist, "Shortlist Probability (RandomForest)"
    )

    joblib.dump(hire_pipe, artifacts_dir / HIRE_MODEL_PATH.name)
    joblib.dump(shortlist_pipe, artifacts_dir / SHORTLIST_MODEL_PATH.name)

    report = {
        "trained_at": datetime.now(timezone.utc).isoformat(),
        "records_used": int(len(df)),
        "hire_model": hire_metrics,
        "shortlist_model": shortlist_metrics,
    }
    (artifacts_dir / METRICS_PATH.name).write_text(
        json.dumps(report, indent=2), encoding="utf-8"
    )
    return report


if __name__ == "__main__":
    summary = train_models()
    print(json.dumps(summary, indent=2))
