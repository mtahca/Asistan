import json
import threading
import unittest
from pathlib import Path

import httpx
import live
from llm import GeminiText, GeminiError, GEMINI_MODELS, model_choices, require_keys, OpenAIResponses, OpenAIError


def result(text, stop="STOP"):
    return {"candidates": [{"content": {"parts": [{"thought": True, "text": "hidden"}, {"text": text}]},
                            "finishReason": stop}]}


class GeminiTextTests(unittest.TestCase):
    def client(self, handler):
        http = httpx.Client(transport=httpx.MockTransport(handler))
        self.addCleanup(http.close)
        return GeminiText("private-test", 8, http)

    def test_independent_voice_call_and_summary(self):
        values = dict(LLM_PROVIDER="google", GEMINI_MODEL="gemini-3.5-flash-lite",
                      GEMINI_LIVE_MODEL="gemini-4-live", SUMMARY_PROVIDER="google", SUMMARY_MODEL="gemini-4-hydrogen")
        choices = model_choices(values)
        self.assertEqual([v.model for v in choices], ["gemini-3.5-flash-lite", "gemini-4-hydrogen"])
        with self.assertRaisesRegex(RuntimeError, "Gemini"):
            require_keys({}, choices)
        require_keys({"GEMINI_API_KEY": "test"}, choices)
        self.assertEqual(model_choices(dict(SUMMARY_PROVIDER="google"))[1].model, "gemini-3.5-flash-lite")
        with self.assertRaises(ValueError):
            model_choices(dict(LLM_PROVIDER="google", GEMINI_MODEL="gemini-4-live"))

    def test_catalog_and_speed_settings(self):
        source = (Path(__file__).resolve().parents[1] / "app/ModelConfiguration.swift").read_text()
        for model, level in GEMINI_MODELS.items():
            self.assertIn('provider: "google", model: "' + model + '"', source)
            config = GeminiText.payload(model, "test", [], 100)["generationConfig"]
            self.assertEqual(config["thinkingConfig"], {"thinkingLevel": level})
        with self.assertRaises(GeminiError):
            GeminiText.payload("gemini-4-live", "", [], 100)

    def test_stream_mapping_and_thought_filter(self):
        request = []
        def handler(r):
            request.append(r)
            return httpx.Response(200, content="".join("data: " + json.dumps(v) + "\n\n" for v in
                (result("Merhaba", None), result(" dünya."))))
        client = self.client(handler)
        messages = [{"role": "user", "content": "A"}, {"role": "assistant", "content": "B"}]
        with client.stream_text("gemini-3.5-flash-lite", "test", messages, 220, threading.Event()) as text:
            self.assertEqual("".join(text), "Merhaba dünya.")
        self.assertEqual(request[0].headers["x-goog-api-key"], "private-test")
        self.assertNotIn("private-test", str(request[0].url))
        self.assertIn(":streamGenerateContent?alt=sse", str(request[0].url))
        body = json.loads(request[0].content)
        self.assertEqual(body["systemInstruction"]["parts"][0]["text"], "test")
        self.assertEqual([m["role"] for m in body["contents"]], ["user", "model", "user"])
        self.assertEqual(len(messages), 2)

    def test_complete_text_and_reject_incomplete(self):
        c = self.client(lambda r: httpx.Response(200, json=result("Özet")))
        self.assertEqual(c.complete("gemini-4-hydrogen", "test", [], 700), "Özet")
        for value in (result("abc", "MAX_TOKENS"), result("", "SAFETY"), {}, result(""), {"error": "private-test"}):
            c = self.client(lambda r: httpx.Response(200, json=value))
            with self.assertRaises(GeminiError) as ctx:
                c.complete("gemini-4-hydrogen", "test", [], 700)
            self.assertNotIn("private-test", str(ctx.exception))

    def test_cancel_and_incomplete_stream(self):
        c = self.client(lambda r: httpx.Response(200, content="data: " + json.dumps(result("tek", None)) + "\n\n"))
        cancel = threading.Event()
        with c.stream_text("gemini-4-hydrogen", "", [], 80, cancel) as chunks:
            self.assertEqual(next(chunks), "tek")
            cancel.set()
            self.assertEqual(list(chunks), [])
        with self.assertRaises(GeminiError):
            with c.stream_text("gemini-4-hydrogen", "", [], 80, threading.Event()) as chunks:
                list(chunks)

    def test_credentials_not_in_errors(self):
        for code in (400, 403, 404, 429, 500):
            client = self.client(lambda r: httpx.Response(code, text="private-test"))
            with self.assertRaises(GeminiError) as ctx:
                client.complete("gemini-4-hydrogen", "", [], 700)
            self.assertNotIn("private-test", str(ctx.exception))

    def test_expired_key_sanitized_for_openai_text_and_live(self):
        error = {"error": {"code": "expired_secret_key", "message": "private-test"}}
        with httpx.Client(transport=httpx.MockTransport(lambda r: httpx.Response(401, json=error))) as http:
            client = OpenAIResponses("key", 8, http)
            self.assertEqual(client.payload("gpt-6.2-sol", "", [], 80, True)["reasoning"]["effort"], "low")
            with self.assertRaisesRegex(OpenAIError, "süresi doldu") as ctx:
                with client.stream_text("gpt-6-luna", "", [], 80, threading.Event()) as chunks:
                    list(chunks)
            self.assertNotIn("private-test", str(ctx.exception))
        def fail(*args, **kwargs):
            e = RuntimeError("private-test")
            e.status_code, e.resp_body = 401, json.dumps(error).encode()
            raise e
        with self.assertRaisesRegex(live.LiveError, "süresi doldu") as ctx:
            live.LiveConnection("key", factory=fail)
        self.assertNotIn("private-test", str(ctx.exception))
