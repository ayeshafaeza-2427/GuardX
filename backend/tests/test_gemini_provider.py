from __future__ import annotations

import asyncio
from pathlib import Path
from unittest.mock import AsyncMock, patch

import httpx
import pytest

from app.ai.provider import GuardXAIProvider
from app.core.config import ENV_FILE_PATH, Settings


def _make_provider(**overrides) -> GuardXAIProvider:
    prov = GuardXAIProvider()
    params = {
        "AI_PROVIDER": "gemini",
        "GEMINI_API_KEY": "fake-secret-test-key-xyz",
        "GEMINI_MODEL_NAME": "gemini-3.5-flash-lite",
        **overrides,
    }
    prov.settings = Settings(_env_file=None, **params)
    return prov


def _mock_async_client(response: httpx.Response | Exception, captured: dict | None = None):
    class _FakeClient:
        def __init__(self, *args, **kwargs):
            pass

        async def __aenter__(self):
            return self

        async def __aexit__(self, exc_type, exc, tb):
            return False

        async def post(self, url, **kwargs):
            if captured is not None:
                captured["url"] = url
                captured["kwargs"] = kwargs
            if isinstance(response, Exception):
                raise response
            return response

    return _FakeClient


def test_env_file_path_is_absolute_backend_env():
    assert ENV_FILE_PATH.is_absolute()
    assert ENV_FILE_PATH.name == ".env"
    assert ENV_FILE_PATH.parent.name == "backend"


def test_status_summary_honest_states():
    prov_no_key = _make_provider(GEMINI_API_KEY="")
    assert prov_no_key.status_summary()["status"] == "missing_api_key"
    assert prov_no_key.status_summary()["key_configured"] is False

    prov_unverified = _make_provider()
    assert prov_unverified.status_summary()["status"] == "configured_unverified"
    assert prov_unverified.status_summary()["key_configured"] is True

    prov_fallback = _make_provider(AI_PROVIDER="fallback", GEMINI_API_KEY="")
    assert prov_fallback.status_summary()["status"] == "fallback"


def test_missing_api_key_fallback_and_category():
    prov = _make_provider(GEMINI_API_KEY="   ")
    res = asyncio.run(prov.generate_safety_reply("Give me first-aid guidance"))
    assert res.provider == "fallback"
    assert res.used_fallback is True
    assert "missing_api_key" in res.confidence_note
    assert "unavailable" in res.content.lower()
    assert prov.status_summary()["status"] == "missing_api_key"


@pytest.mark.parametrize(
    ("status_code", "payload", "expected_category"),
    [
        (401, {"error": {"status": "UNAUTHENTICATED", "message": "Invalid credentials fake-secret-test-key-xyz"}}, "invalid_api_key"),
        (400, {"error": {"status": "INVALID_ARGUMENT", "message": "API key not valid. Please pass a valid API key."}}, "invalid_api_key"),
        (403, {"error": {"status": "PERMISSION_DENIED", "message": "Model access denied"}}, "permission_or_model_error"),
        (404, {"error": {"status": "NOT_FOUND", "message": "models/gemini-2.0-flash is no longer available"}}, "permission_or_model_error"),
        (429, {"error": {"status": "RESOURCE_EXHAUSTED", "message": "Quota exceeded"}}, "rate_limit"),
        (503, {"error": {"status": "UNAVAILABLE", "message": "High demand"}}, "upstream_unavailable"),
    ],
)
def test_gemini_http_error_categories_and_redaction(status_code, payload, expected_category):
    prov = _make_provider()
    resp = httpx.Response(status_code, json=payload)
    with patch("app.ai.provider.httpx.AsyncClient", _mock_async_client(resp)):
        res = asyncio.run(prov.generate_safety_reply("Safety tips for night walking"))
    assert res.provider == "fallback"
    assert res.used_fallback is True
    assert expected_category in res.confidence_note
    assert "fake-secret-test-key-xyz" not in res.confidence_note
    assert "fake-secret-test-key-xyz" not in res.content
    assert prov.status_summary()["status"] == f"degraded:{expected_category}"


@pytest.mark.parametrize(
    ("exc", "expected_category"),
    [
        (httpx.ReadTimeout("read timed out"), "timeout"),
        (httpx.ConnectError("DNS lookup failed"), "network_error"),
        (RuntimeError("unexpected SDK boom fake-secret-test-key-xyz"), "sdk_exception"),
    ],
)
def test_gemini_exception_categories_and_redaction(exc, expected_category):
    prov = _make_provider()
    with patch("app.ai.provider.httpx.AsyncClient", _mock_async_client(exc)):
        res = asyncio.run(prov.generate_safety_reply("Earthquake preparedness"))
    assert res.provider == "fallback"
    assert res.used_fallback is True
    assert expected_category in res.confidence_note
    assert "fake-secret-test-key-xyz" not in res.confidence_note
    assert prov.status_summary()["status"] == f"degraded:{expected_category}"


def test_gemini_invalid_and_empty_responses():
    prov = _make_provider()
    for resp in [
        httpx.Response(200, text="not-json"),
        httpx.Response(200, json={"candidates": []}),
        httpx.Response(200, json={"promptFeedback": {"blockReason": "SAFETY"}}),
        httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": "   "}]}, "finishReason": "STOP"}]}),
        httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": "internal thought", "thought": True}]}, "finishReason": "MAX_TOKENS"}]}),
    ]:
        with patch("app.ai.provider.httpx.AsyncClient", _mock_async_client(resp)):
            res = asyncio.run(prov.generate_safety_reply("Help"))
        assert res.provider == "fallback"
        assert res.used_fallback is True
        assert "invalid_response" in res.confidence_note


def test_gemini_uses_header_key_and_skips_thought_parts():
    prov = _make_provider()
    captured: dict = {}
    resp = httpx.Response(
        200,
        json={
            "modelVersion": "gemini-3.5-flash-lite",
            "candidates": [
                {
                    "finishReason": "STOP",
                    "content": {
                        "parts": [
                            {"text": "hidden reasoning", "thought": True},
                            {"text": "Stay on well-lit streets and share your live location."},
                        ]
                    },
                }
            ],
        },
    )
    with patch("app.ai.provider.httpx.AsyncClient", _mock_async_client(resp, captured)):
        res = asyncio.run(prov.generate_safety_reply("Tips for walking alone"))
    assert res.provider == "gemini"
    assert res.used_fallback is False
    assert res.model == "gemini-3.5-flash-lite"
    assert res.content == "Stay on well-lit streets and share your live location."
    assert "params" not in captured["kwargs"]
    assert captured["kwargs"]["headers"]["x-goog-api-key"] == "fake-secret-test-key-xyz"
    assert "fake-secret-test-key-xyz" not in captured["url"]
    assert prov.status_summary()["status"] == "healthy"


def _mock_sequence_client(sequence: list[httpx.Response | Exception], calls: list[float] | None = None):
    idx = 0

    class _SeqClient:
        def __init__(self, *args, **kwargs):
            if calls is not None:
                calls.append(float(kwargs.get("timeout", 0)))

        async def __aenter__(self):
            return self

        async def __aexit__(self, exc_type, exc, tb):
            return False

        async def post(self, url, **kwargs):
            nonlocal idx
            item = sequence[min(idx, len(sequence) - 1)]
            idx += 1
            if isinstance(item, Exception):
                raise item
            return item

    return _SeqClient


def test_gemini_retries_transient_503_and_recovers():
    prov = _make_provider(AI_MAX_RETRIES=2, AI_RETRY_BASE_SECONDS=0.5)
    sleeps: list[float] = []

    async def fake_sleep(delay: float):
        sleeps.append(delay)

    seq = [
        httpx.Response(503, json={"error": {"status": "UNAVAILABLE", "message": "High demand"}}),
        httpx.Response(503, json={"error": {"status": "UNAVAILABLE", "message": "High demand"}}),
        httpx.Response(
            200,
            json={
                "modelVersion": "gemini-3.5-flash-lite",
                "candidates": [{"finishReason": "STOP", "content": {"parts": [{"text": "Recovered reply."}]}}],
            },
        ),
    ]
    with (
        patch("app.ai.provider.httpx.AsyncClient", _mock_sequence_client(seq)),
        patch("app.ai.provider.asyncio.sleep", side_effect=fake_sleep),
    ):
        res = asyncio.run(prov.generate_safety_reply("Quick safety tip"))
    assert res.provider == "gemini"
    assert res.used_fallback is False
    assert res.content == "Recovered reply."
    assert sleeps == [0.5, 1.0]
    assert prov.status_summary()["status"] == "healthy"


def test_gemini_503_exhausts_retries_and_falls_back():
    prov = _make_provider(AI_MAX_RETRIES=2, AI_RETRY_BASE_SECONDS=0.5)
    sleeps: list[float] = []
    timeouts: list[float] = []

    async def fake_sleep(delay: float):
        sleeps.append(delay)

    err_503 = httpx.Response(503, json={"error": {"status": "UNAVAILABLE", "message": "High demand"}})
    with (
        patch("app.ai.provider.httpx.AsyncClient", _mock_sequence_client([err_503, err_503, err_503], timeouts)),
        patch("app.ai.provider.asyncio.sleep", side_effect=fake_sleep),
    ):
        res = asyncio.run(prov.generate_safety_reply("Give me first-aid guidance"))
    assert res.provider == "fallback"
    assert res.used_fallback is True
    assert "upstream_unavailable" in res.confidence_note
    assert "unavailable" in res.content.lower()
    assert sleeps == [0.5, 1.0]
    assert len(timeouts) == 3
    assert prov.status_summary()["status"] == "degraded:upstream_unavailable"


def test_gemini_does_not_retry_non_retryable_404_or_401():
    prov = _make_provider(AI_MAX_RETRIES=2, AI_RETRY_BASE_SECONDS=0.5)
    sleeps: list[float] = []
    calls: list[float] = []

    async def fake_sleep(delay: float):
        sleeps.append(delay)

    for status_code, err_status in [(404, "NOT_FOUND"), (401, "UNAUTHENTICATED")]:
        calls.clear()
        sleeps.clear()
        resp = httpx.Response(status_code, json={"error": {"status": err_status, "message": "Permanent error"}})
        with (
            patch("app.ai.provider.httpx.AsyncClient", _mock_sequence_client([resp], calls)),
            patch("app.ai.provider.asyncio.sleep", side_effect=fake_sleep),
        ):
            res = asyncio.run(prov.generate_safety_reply("Help"))
        assert res.provider == "fallback"
        assert res.used_fallback is True
        assert len(calls) == 1
        assert sleeps == []


def test_gemini_respects_excessive_retry_after_cap():
    prov = _make_provider(AI_MAX_RETRIES=2, AI_RETRY_BASE_SECONDS=0.5)
    sleeps: list[float] = []
    calls: list[float] = []

    async def fake_sleep(delay: float):
        sleeps.append(delay)

    resp = httpx.Response(
        503,
        headers={"retry-after": "30"},
        json={"error": {"status": "UNAVAILABLE", "message": "Try again later"}},
    )
    with (
        patch("app.ai.provider.httpx.AsyncClient", _mock_sequence_client([resp], calls)),
        patch("app.ai.provider.asyncio.sleep", side_effect=fake_sleep),
    ):
        res = asyncio.run(prov.generate_safety_reply("Help"))
    assert res.provider == "fallback"
    assert res.used_fallback is True
    assert len(calls) == 1
    assert sleeps == []
    assert "upstream_unavailable" in res.confidence_note
