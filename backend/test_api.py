import unittest
from unittest.mock import patch

from fastapi.testclient import TestClient

from backend.api import app


class PredictorTests(unittest.TestCase):
    def setUp(self):
        self.context = TestClient(app)
        self.client = self.context.__enter__()
        self.payload = {
            "module_name": "Dart", "average_score": 11, "last_score": 10,
            "trend_delta": -2, "total_minutes": 180,
            "assessment_count": 3, "coefficient": 2,
        }

    def tearDown(self):
        self.context.__exit__(None, None, None)

    def test_real_model_metadata_and_prediction(self):
        health = self.client.get("/health")
        self.assertEqual(health.status_code, 200)
        self.assertEqual(health.json()["model"], "Ridge Regression")
        self.assertEqual(health.json()["metrics"], {"mae": 0.682, "r2": 0.963})
        response = self.client.post("/predict", json=self.payload)
        self.assertEqual(response.status_code, 200)
        result = response.json()
        self.assertGreaterEqual(result["predicted_next_score"], 0)
        self.assertLessEqual(result["predicted_next_score"], 20)
        self.assertIn(result["priority"], ["forte", "moyenne", "faible"])
        self.assertIn("synthétiques", result["limitations"])

    def test_validation(self):
        for key, value in [
            ("assessment_count", 1), ("coefficient", 0),
            ("average_score", 21), ("total_minutes", -1),
            ("last_score", -1), ("trend_delta", 21),
        ]:
            with self.subTest(key=key):
                response = self.client.post("/predict", json={**self.payload, key: value})
                self.assertEqual(response.status_code, 422)

    def test_unavailable_model(self):
        app.state.artifact = None
        self.assertEqual(self.client.get("/health").status_code, 503)
        self.assertEqual(self.client.post("/predict", json=self.payload).status_code, 503)

    def test_prediction_clamped_and_nonfinite_rejected(self):
        model = app.state.artifact["model"]
        for raw, expected in [(-5, 0), (25, 20)]:
            with patch.object(model, "predict", return_value=[raw]):
                result = self.client.post("/predict", json=self.payload)
                self.assertEqual(result.json()["predicted_next_score"], expected)
        with patch.object(model, "predict", return_value=[float("nan")]):
            self.assertEqual(self.client.post("/predict", json=self.payload).status_code, 503)


if __name__ == "__main__":
    unittest.main()
