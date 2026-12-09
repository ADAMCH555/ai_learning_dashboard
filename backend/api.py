
from contextlib import asynccontextmanager
import logging
import math
from pathlib import Path

import joblib
import pandas as pd
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, ConfigDict, Field

FEATURES = [
    "average_score", "last_score", "trend_delta", "total_minutes",
    "assessment_count", "coefficient",
]
MODEL_PATH = Path(__file__).resolve().parent / "student_predictor.joblib"
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.artifact = None
    try:
        artifact = joblib.load(MODEL_PATH)
        if not isinstance(artifact, dict) or not hasattr(artifact.get("model"), "predict"):
            raise ValueError("Format du modèle invalide")
        if list(artifact.get("features", FEATURES)) != FEATURES:
            raise ValueError("Les variables du modèle ne correspondent pas au contrat API")
        app.state.artifact = artifact
    except Exception:
        logger.exception("Modèle indisponible : la simulation locale reste utilisable")
    yield


app = FastAPI(
    title="AI Learning Dashboard - ML Predictor API",
    description="Prédictions indicatives de performance académique",
    version="1.0.0",
    lifespan=lifespan,
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type"],
)


class PredictionRequest(BaseModel):
    model_config = ConfigDict(allow_inf_nan=False)

    module_name: str = Field(min_length=1, max_length=200)
    average_score: float = Field(ge=0, le=20)
    last_score: float = Field(ge=0, le=20)
    trend_delta: float = Field(ge=-20, le=20)
    total_minutes: int = Field(ge=0)
    assessment_count: int = Field(ge=2)
    coefficient: float = Field(gt=0)


def get_artifact():
    artifact = getattr(app.state, "artifact", None)
    if artifact is None:
        raise HTTPException(status_code=503, detail="Modèle indisponible")
    return artifact


def metadata(artifact):
    return {
        "model": artifact.get("model_name", type(artifact["model"]).__name__),
        "metrics": artifact.get("metrics", {}),
        "limitations": artifact.get(
            "limitations",
            "Données synthétiques anonymisées ; aide à la révision uniquement.",
        ),
    }


@app.get("/health")
def health_check():
    return {"status": "ok", **metadata(get_artifact())}


@app.post("/predict")
def predict_next_score(payload: PredictionRequest):
    artifact = get_artifact()
    features = pd.DataFrame([payload.model_dump(include=set(FEATURES))], columns=FEATURES)
    try:
        raw_prediction = float(artifact["model"].predict(features)[0])
        if not math.isfinite(raw_prediction):
            raise ValueError("Prédiction non finie")
    except Exception as exc:
        logger.exception("Échec de la prédiction")
        raise HTTPException(status_code=503, detail="Prédiction indisponible") from exc
    predicted = round(max(0.0, min(20.0, raw_prediction)), 2)
    if predicted < 10:
        priority = "forte"
        advice = "Planifier une révision approfondie des bases."
    elif predicted < 13 or predicted < payload.average_score:
        priority = "moyenne"
        advice = "Consolidation recommandée pour stabiliser ou améliorer la moyenne."
    else:
        priority = "faible"
        advice = "Poursuivre l’entraînement et l’approfondissement."
    info = metadata(artifact)
    return {
        "module_name": payload.module_name,
        "predicted_next_score": predicted,
        "priority": priority,
        "reason": f"Prochaine note estimée à {predicted:.2f}/20. {advice}",
        "badge": f"Modèle IA ({info['model']} | MAE : {info['metrics'].get('mae', 'N/A')})",
        **info,
    }
