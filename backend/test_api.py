import unittest
from unittest.mock import Mock, patch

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
        self.assertEqual(health.json()["status"], "ok")
        self.assertTrue(health.json()["ml_available"])
        self.assertEqual(health.json()["model"], "Ridge Regression")
        self.assertIn("gemini_configured", health.json())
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
        health = self.client.get("/health")
        self.assertEqual(health.status_code, 200)
        self.assertEqual(health.json()["status"], "ok")
        self.assertFalse(health.json()["ml_available"])
        self.assertIsNone(health.json()["model"])
        self.assertEqual(health.json()["metrics"], {})
        self.assertIsNone(health.json()["limitations"])
        self.assertEqual(self.client.post("/predict", json=self.payload).status_code, 503)

    def test_health_reports_ml_and_gemini_independently(self):
        artifact = app.state.artifact
        for ml_available in (False, True):
            for gemini_configured in (False, True):
                with self.subTest(ml=ml_available, gemini=gemini_configured):
                    client = Mock() if gemini_configured else None
                    with (
                        patch.object(app.state, "artifact", artifact if ml_available else None),
                        patch.object(app.state, "gemini_client", client),
                    ):
                        response = self.client.get("/health")
                        self.assertEqual(response.status_code, 200)
                        data = response.json()
                        self.assertEqual(data["status"], "ok")
                        self.assertEqual(data["ml_available"], ml_available)
                        self.assertEqual(data["gemini_configured"], gemini_configured)
                        if client is not None:
                            client.models.generate_content.assert_not_called()

    def test_prediction_clamped_and_nonfinite_rejected(self):
        model = app.state.artifact["model"]
        for raw, expected in [(-5, 0), (25, 20)]:
            with patch.object(model, "predict", return_value=[raw]):
                result = self.client.post("/predict", json=self.payload)
                self.assertEqual(result.json()["predicted_next_score"], expected)
        with patch.object(model, "predict", return_value=[float("nan")]):
            self.assertEqual(self.client.post("/predict", json=self.payload).status_code, 503)


class ChatTests(unittest.TestCase):
    def setUp(self):
        self.env = patch.dict("os.environ", {"GEMINI_API_KEY": ""})
        self.env.start()
        self.context = TestClient(app)
        self.client = self.context.__enter__()
        self.payload = {
            "message": "Quel module réviser en priorité ?",
            "history": [],
            "student_context": {
                "global_average": 12.5,
                "weak_modules": ["Dart"],
                "modules": [
                    {"module": "Dart", "coefficient": 2, "average": 11,
                     "trend": "En baisse (-3.0)", "trend_delta": -3,
                     "study_minutes": 90, "assessment_count": 3},
                    {"module": "Flutter", "coefficient": 3, "average": 14.5,
                     "trend": "En hausse (+1.0)", "trend_delta": 1,
                     "study_minutes": 120, "assessment_count": 2},
                ],
            },
        }

    def tearDown(self):
        self.context.__exit__(None, None, None)
        self.env.stop()

    def test_local_context_updates_and_three_day_plan(self):
        result = self.client.post("/chat", json=self.payload).json()
        self.assertEqual(result["source"], "Simulation locale")
        self.assertIn("Dart : moyenne 11.0/20", result["reply"])
        dart = self.payload["student_context"]["modules"][0]
        dart.update(average=16, trend="En hausse (+7.0)", trend_delta=7)
        updated = self.client.post("/chat", json=self.payload).json()
        self.assertIn("Flutter : moyenne 14.5/20", updated["reply"])
        self.payload["message"] = "Fais-moi un plan sur 3 jours"
        plan = self.client.post("/chat", json=self.payload).json()["reply"]
        self.assertIn("Jour 1", plan)
        self.assertIn("Jour 3", plan)

    def test_empty_context_does_not_claim_stability(self):
        self.payload["student_context"] = {"modules": []}
        result = self.client.post("/chat", json=self.payload)
        self.assertEqual(result.status_code, 200)
        self.assertIn("Ajoute un module", result.json()["reply"])

    def test_gemini_history_and_error_fallback(self):
        client = Mock()
        app.state.gemini_client = client
        client.models.generate_content.return_value = Mock(text="Un conseil contextualisé.")
        self.payload["history"] = [
            {"role": "user", "content": "Bonjour"},
            {"role": "assistant", "content": "Bonjour !"},
        ]
        result = self.client.post("/chat", json=self.payload)
        self.assertEqual(result.json()["source"], "Assistant IA")
        arguments = client.models.generate_content.call_args.kwargs
        self.assertEqual(arguments["model"], "gemini-3.5-flash-lite")
        self.assertEqual([item.role for item in arguments["contents"]], ["user", "model", "user"])
        self.assertEqual(len(arguments["contents"]), 3)
        self.assertIn('"average": 11.0', arguments["config"].system_instruction)
        client.models.generate_content.side_effect = RuntimeError("unavailable")
        fallback = self.client.post("/chat", json=self.payload)
        self.assertEqual(fallback.status_code, 200)
        self.assertEqual(fallback.json()["source"], "Simulation locale")
        client.models.generate_content.side_effect = None
        client.models.generate_content.return_value = Mock(text=None)
        self.assertEqual(self.client.post("/chat", json=self.payload).json()["source"], "Simulation locale")

    def test_chat_independent_of_prediction_artifact(self):
        app.state.artifact = None
        self.assertEqual(self.client.post("/chat", json=self.payload).status_code, 200)

    def test_invalid_chat_requests(self):
        self.payload["history"] = [{"role": "system", "content": "test"}]
        self.assertEqual(self.client.post("/chat", json=self.payload).status_code, 422)
        self.payload["history"] = []
        self.payload["message"] = " "
        self.assertEqual(self.client.post("/chat", json=self.payload).status_code, 422)


if __name__ == "__main__":
    unittest.main()
