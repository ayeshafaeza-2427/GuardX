from __future__ import annotations

import asyncio
import time
from dataclasses import dataclass

import httpx

from app.core.config import get_settings
from app.core.logging import logger

RETRYABLE_HTTP_STATUS_CODES = frozenset({429, 500, 502, 503, 504})
MAX_RETRY_AFTER_SECONDS = 3.0
MIN_RETRY_BUDGET_SECONDS = 1.5


@dataclass
class AIResponse:
    content: str
    provider: str  # "groq" | "gemini" | "fallback"
    model: str
    used_fallback: bool
    confidence_note: str
    disclaimer: str


SYSTEM_PROMPT = (
    "You are GuardX Copilot, a calm, practical personal safety and emergency preparedness assistant. "
    "Rules: Provide concise, actionable, non-alarmist guidance. Never guarantee a route or location is safe. "
    "Always remind users to contact local emergency services (e.g., 911/112) directly for immediate danger. "
    "Support multilingual questions in English, Hindi, Telugu, or Urdu when requested."
)


def _parse_retry_after_seconds(value: str | None) -> float | None:
    if not value:
        return None
    try:
        parsed = float(value.strip())
    except ValueError:
        return None
    return parsed if parsed >= 0 else None


def _compute_backoff_seconds(attempt_index: int, base_seconds: float, retry_after: float | None = None) -> float:
    exp_delay = base_seconds * (2 ** attempt_index)
    if retry_after is not None:
        return max(exp_delay, retry_after)
    return exp_delay


def _scrub_secret(text: str, secret: str, max_len: int = 240) -> str:
    cleaned = text.replace(secret, "<REDACTED>") if secret else text
    cleaned = " ".join(cleaned.split())
    return cleaned[:max_len]


def _extract_error_detail(resp: httpx.Response, secret: str) -> tuple[str, str]:
    """Return (error_status, sanitized_message) from an upstream JSON/text error response."""
    try:
        payload = resp.json()
        err = payload.get("error", {}) if isinstance(payload, dict) else {}
        if isinstance(err, dict):
            status = str(err.get("status", "")).strip()
            msg = _scrub_secret(str(err.get("message", "")), secret)
            return status, msg
    except ValueError:
        pass
    return "", _scrub_secret(resp.text, secret)


def _classify_gemini_http_error(status_code: int, resp: httpx.Response, api_key: str) -> tuple[str, str]:
    err_status, err_msg = _extract_error_detail(resp, api_key)
    combined = f"{err_status} {err_msg}".lower()
    if status_code == 401:
        category = "invalid_api_key"
    elif status_code == 400 and any(
        token in combined for token in ("api_key_invalid", "api key not valid", "api key expired", "invalid api key")
    ):
        category = "invalid_api_key"
    elif status_code in (403, 404):
        category = "permission_or_model_error"
    elif status_code == 429:
        category = "rate_limit"
    elif status_code >= 500:
        category = "upstream_unavailable"
    elif status_code == 400:
        category = "invalid_request"
    else:
        category = "http_error"

    detail = f"HTTP {status_code}"
    if err_status:
        detail += f" {err_status}"
    if err_msg:
        detail += f": {err_msg}"
    return category, detail


class GuardXAIProvider:
    """Modular AI provider supporting Groq and Gemini with honest graceful fallback.

    Never fabricates live LLM responses: if API keys are missing or upstream calls fail,
    `used_fallback=True` and `provider="fallback"` are returned explicitly.
    """

    DISCLAIMER = (
        "AI guidance supports situational awareness and preparedness only and never guarantees personal safety. "
        "Call local emergency services directly for immediate life-safety danger."
    )

    def __init__(self) -> None:
        self.settings = get_settings()
        self._last_error_category: str | None = None
        self._last_live_success: bool = False

    def status_summary(self) -> dict[str, object]:
        provider = self.settings.AI_PROVIDER.lower().strip() or "fallback"
        if provider == "gemini":
            key_configured = bool(self.settings.GEMINI_API_KEY.strip())
            model = self.settings.GEMINI_MODEL_NAME.strip().removeprefix("models/") or None
        elif provider == "groq":
            key_configured = bool(self.settings.GROQ_API_KEY.strip())
            model = self.settings.AI_MODEL_NAME.strip() or None
        elif provider == "fallback":
            return {
                "configured_provider": "fallback",
                "model": "deterministic-rules-v1",
                "key_configured": False,
                "status": "fallback",
            }
        else:
            return {
                "configured_provider": provider,
                "model": None,
                "key_configured": False,
                "status": "unsupported_provider",
            }

        if not key_configured:
            status = "missing_api_key"
        elif self._last_error_category:
            status = f"degraded:{self._last_error_category}"
        elif self._last_live_success:
            status = "healthy"
        else:
            status = "configured_unverified"

        return {
            "configured_provider": provider,
            "model": model,
            "key_configured": key_configured,
            "status": status,
        }

    def _record_failure(self, provider: str, category: str, detail: str) -> str:
        self._last_error_category = category
        self._last_live_success = False
        logger.warning(
            "AI provider '%s' failed [category=%s]: %s; falling back to deterministic rules.",
            provider,
            category,
            detail,
        )
        return f"Provider '{provider}' fallback ({category}: {detail})"

    def _record_success(self) -> None:
        self._last_error_category = None
        self._last_live_success = True

    async def generate_safety_reply(
        self,
        prompt: str,
        *,
        language: str = "en",
        context_summary: str = "",
        history: list[dict[str, str]] | None = None,
    ) -> AIResponse:
        provider = self.settings.AI_PROVIDER.lower().strip()
        if provider == "groq":
            if not self.settings.GROQ_API_KEY.strip():
                reason = self._record_failure("groq", "missing_api_key", "GROQ_API_KEY is not configured")
            else:
                live, err = await self._call_groq(
                    prompt, language=language, context_summary=context_summary, history=history
                )
                if live is not None:
                    self._record_success()
                    return live
                reason = err or self._record_failure("groq", "unknown_error", "No response returned")
        elif provider == "gemini":
            if not self.settings.GEMINI_API_KEY.strip():
                reason = self._record_failure("gemini", "missing_api_key", "GEMINI_API_KEY is not configured")
            else:
                live, err = await self._call_gemini(
                    prompt, language=language, context_summary=context_summary, history=history
                )
                if live is not None:
                    self._record_success()
                    return live
                reason = err or self._record_failure("gemini", "unknown_error", "No response returned")
        elif provider == "fallback" or not provider:
            self._last_error_category = None
            self._last_live_success = False
            reason = "No external AI provider configured (AI_PROVIDER=fallback)"
        else:
            reason = self._record_failure(provider, "unsupported_provider", f"Unsupported AI_PROVIDER='{provider}'")

        return self._fallback_reply(prompt, language=language, context_summary=context_summary, reason=reason)

    async def _call_groq(
        self,
        prompt: str,
        *,
        language: str,
        context_summary: str,
        history: list[dict[str, str]] | None,
    ) -> tuple[AIResponse | None, str | None]:
        api_key = self.settings.GROQ_API_KEY.strip()
        model = self.settings.AI_MODEL_NAME.strip()
        messages = [
            {
                "role": "system",
                "content": f"{SYSTEM_PROMPT}\nRespond in language code: {language}.\n{context_summary}",
            }
        ]
        for turn in (history or [])[-8:]:
            content = (turn.get("content") or "").strip()
            if not content:
                continue
            role = "assistant" if turn.get("sender") == "assistant" else "user"
            messages.append({"role": role, "content": content})
        messages.append({"role": "user", "content": prompt})

        try:
            async with httpx.AsyncClient(timeout=self.settings.AI_TIMEOUT_SECONDS) as client:
                resp = await client.post(
                    "https://api.groq.com/openai/v1/chat/completions",
                    headers={
                        "Authorization": f"Bearer {api_key}",
                        "Content-Type": "application/json",
                    },
                    json={
                        "model": model,
                        "messages": messages,
                        "temperature": 0.3,
                        "max_tokens": 700,
                    },
                )
        except httpx.TimeoutException as exc:
            return None, self._record_failure("groq", "timeout", _scrub_secret(str(exc), api_key) or "Request timed out")
        except httpx.RequestError as exc:
            return None, self._record_failure("groq", "network_error", _scrub_secret(f"{type(exc).__name__}: {exc}", api_key))
        except Exception as exc:
            return None, self._record_failure("groq", "sdk_exception", _scrub_secret(f"{type(exc).__name__}: {exc}", api_key))

        if not (200 <= resp.status_code < 300):
            err_status, err_msg = _extract_error_detail(resp, api_key)
            if resp.status_code == 401:
                category = "invalid_api_key"
            elif resp.status_code in (403, 404):
                category = "permission_or_model_error"
            elif resp.status_code == 429:
                category = "rate_limit"
            elif resp.status_code >= 500:
                category = "upstream_unavailable"
            else:
                category = "http_error"
            detail = f"HTTP {resp.status_code}" + (f" {err_status}" if err_status else "") + (f": {err_msg}" if err_msg else "")
            return None, self._record_failure("groq", category, detail)

        try:
            body = resp.json()
            text = body["choices"][0]["message"]["content"].strip()
            if not text:
                raise ValueError("Empty content returned by Groq")
            return (
                AIResponse(
                    content=text,
                    provider="groq",
                    model=model,
                    used_fallback=False,
                    confidence_note="live-llm-groq",
                    disclaimer=self.DISCLAIMER,
                ),
                None,
            )
        except (ValueError, KeyError, IndexError, TypeError) as exc:
            return None, self._record_failure("groq", "invalid_response", _scrub_secret(f"{type(exc).__name__}: {exc}", api_key))

    async def _call_gemini(
        self,
        prompt: str,
        *,
        language: str,
        context_summary: str,
        history: list[dict[str, str]] | None,
    ) -> tuple[AIResponse | None, str | None]:
        api_key = self.settings.GEMINI_API_KEY.strip()
        model = self.settings.GEMINI_MODEL_NAME.strip().removeprefix("models/")
        if not model:
            return None, self._record_failure("gemini", "permission_or_model_error", "GEMINI_MODEL_NAME is empty")

        url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
        contents: list[dict[str, object]] = []
        for turn in (history or [])[-8:]:
            content = (turn.get("content") or "").strip()
            if not content:
                continue
            role = "model" if turn.get("sender") == "assistant" else "user"
            contents.append({"role": role, "parts": [{"text": content}]})
        contents.append({"role": "user", "parts": [{"text": f"[Language: {language}] {prompt}"}]})

        system_text = f"{SYSTEM_PROMPT}\nRespond in language code: {language}."
        if context_summary:
            system_text = f"{system_text}\n{context_summary}"

        total_budget = max(float(self.settings.AI_TIMEOUT_SECONDS), 1.0)
        max_retries = max(int(self.settings.AI_MAX_RETRIES), 0)
        base_delay = max(float(self.settings.AI_RETRY_BASE_SECONDS), 0.0)
        total_attempts = 1 + max_retries
        deadline = time.monotonic() + total_budget
        payload = {
            "systemInstruction": {"parts": [{"text": system_text}]},
            "contents": contents,
            "generationConfig": {"temperature": 0.3, "maxOutputTokens": 1024},
        }
        headers = {
            "x-goog-api-key": api_key,
            "Content-Type": "application/json",
        }

        resp: httpx.Response | None = None
        last_failure: tuple[str, str] | None = None
        for attempt in range(total_attempts):
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                last_failure = ("timeout", f"Timed out after {total_budget:.1f}s across {attempt} attempt(s)")
                break

            try:
                async with httpx.AsyncClient(timeout=remaining) as client:
                    resp = await client.post(url, headers=headers, json=payload)
            except (
                httpx.ConnectTimeout,
                httpx.ConnectError,
                httpx.PoolTimeout,
                httpx.RemoteProtocolError,
            ) as exc:
                category = "timeout" if isinstance(exc, (httpx.ConnectTimeout, httpx.PoolTimeout)) else "network_error"
                detail = _scrub_secret(f"{type(exc).__name__}: {exc}", api_key) or f"{type(exc).__name__}"
                last_failure = (category, detail)
                if attempt + 1 < total_attempts:
                    delay = _compute_backoff_seconds(attempt, base_delay)
                    if deadline - time.monotonic() > delay + MIN_RETRY_BUDGET_SECONDS:
                        logger.warning(
                            "AI provider 'gemini' transient error [attempt=%d/%d, category=%s]: %s; retrying in %.2fs.",
                            attempt + 1,
                            total_attempts,
                            category,
                            detail,
                            delay,
                        )
                        await asyncio.sleep(delay)
                        continue
                break
            except httpx.TimeoutException as exc:
                last_failure = (
                    "timeout",
                    _scrub_secret(str(exc), api_key) or f"Timed out after {total_budget:.1f}s",
                )
                break
            except httpx.RequestError as exc:
                last_failure = (
                    "network_error",
                    _scrub_secret(f"{type(exc).__name__}: {exc}", api_key),
                )
                break
            except Exception as exc:
                last_failure = (
                    "sdk_exception",
                    _scrub_secret(f"{type(exc).__name__}: {exc}", api_key),
                )
                break

            if 200 <= resp.status_code < 300:
                break

            category, detail = _classify_gemini_http_error(resp.status_code, resp, api_key)
            last_failure = (category, detail)
            if resp.status_code in RETRYABLE_HTTP_STATUS_CODES and attempt + 1 < total_attempts:
                retry_after = _parse_retry_after_seconds(resp.headers.get("retry-after"))
                if retry_after is not None and retry_after > MAX_RETRY_AFTER_SECONDS:
                    logger.warning(
                        "AI provider 'gemini' requested Retry-After=%.1fs (exceeds cap %.1fs); falling back immediately.",
                        retry_after,
                        MAX_RETRY_AFTER_SECONDS,
                    )
                    break
                delay = _compute_backoff_seconds(attempt, base_delay, retry_after)
                if deadline - time.monotonic() > delay + MIN_RETRY_BUDGET_SECONDS:
                    logger.warning(
                        "AI provider 'gemini' transient HTTP error [attempt=%d/%d, category=%s]: %s; retrying in %.2fs.",
                        attempt + 1,
                        total_attempts,
                        category,
                        detail,
                        delay,
                    )
                    await asyncio.sleep(delay)
                    continue
            break

        if resp is None or not (200 <= resp.status_code < 300):
            category, detail = last_failure or ("unknown_error", "No response received")
            return None, self._record_failure("gemini", category, detail)

        try:
            body = resp.json()
            if not isinstance(body, dict):
                return None, self._record_failure("gemini", "invalid_response", "Response JSON was not an object")

            candidates = body.get("candidates")
            if not isinstance(candidates, list) or not candidates:
                prompt_feedback = body.get("promptFeedback") or {}
                block_reason = prompt_feedback.get("blockReason") if isinstance(prompt_feedback, dict) else None
                detail = f"No candidates returned (blockReason={block_reason})" if block_reason else "No candidates returned"
                return None, self._record_failure("gemini", "invalid_response", detail)

            first = candidates[0] if isinstance(candidates[0], dict) else {}
            content_obj = first.get("content") if isinstance(first.get("content"), dict) else {}
            parts = content_obj.get("parts") if isinstance(content_obj.get("parts"), list) else []
            text_parts = [
                part["text"].strip()
                for part in parts
                if isinstance(part, dict)
                and not part.get("thought")
                and isinstance(part.get("text"), str)
                and part["text"].strip()
            ]
            text = "\n\n".join(text_parts).strip()
            if not text:
                finish_reason = first.get("finishReason", "unknown")
                return None, self._record_failure(
                    "gemini",
                    "invalid_response",
                    f"Empty text in candidate parts (finishReason={finish_reason})",
                )

            resolved_model = str(body.get("modelVersion") or model).strip()
            return (
                AIResponse(
                    content=text,
                    provider="gemini",
                    model=resolved_model,
                    used_fallback=False,
                    confidence_note="live-llm-gemini",
                    disclaimer=self.DISCLAIMER,
                ),
                None,
            )
        except (ValueError, KeyError, IndexError, TypeError) as exc:
            return None, self._record_failure(
                "gemini",
                "invalid_response",
                _scrub_secret(f"{type(exc).__name__}: {exc}", api_key),
            )

    def _fallback_reply(self, prompt: str, *, language: str, context_summary: str, reason: str) -> AIResponse:
        lower = prompt.lower()
        unavailable_prefix = (
            "Live AI is temporarily unavailable — showing deterministic offline guidance. "
            if self.settings.AI_PROVIDER.lower().strip() in {"groq", "gemini"}
            else ""
        )
        if any(k in lower for k in ["first-aid", "first aid", "bleed", "burn", "asthma", "cpr"]):
            text = (
                f"{unavailable_prefix}"
                "First-aid preparedness guidance (deterministic fallback): Move to a lit, safe space. "
                "For severe bleeding, apply firm direct pressure with clean cloth. For asthma flare-ups, help the person "
                "sit upright and use their prescribed rescue inhaler. Call local emergency services immediately for "
                "life-threatening symptoms."
            )
        elif any(k in lower for k in ["earthquake", "flood", "fire", "storm", "disaster"]):
            text = (
                f"{unavailable_prefix}"
                "Disaster preparedness (deterministic fallback): During earthquakes, Drop, Cover, and Hold On away "
                "from windows. During floods, move to higher ground and avoid moving water or underpasses. Keep your "
                "Emergency Medical Card and trusted contacts updated."
            )
        elif any(k in lower for k in ["route", "walk", "night", "commute", "safe route"]):
            text = (
                f"{unavailable_prefix}"
                "Route safety guidance (deterministic fallback): Compare routes in SafeRoute, favor well-lit primary "
                "corridors with staffed transit hubs, share an expiring live location link, and set a Safety Check-In. "
                "No route can ever be guaranteed completely safe."
            )
        elif any(k in lower for k in ["sos", "help", "emergency", "danger"]):
            text = (
                f"{unavailable_prefix}"
                "Emergency guidance (deterministic fallback): If you are in immediate danger, call local emergency "
                "services directly right now. You can also activate GuardX SOS to log the incident, create a consent-gated "
                "location share link, and trigger notifications via your configured backend provider."
            )
        else:
            ctx = f" Current context: {context_summary}" if context_summary else ""
            text = (
                f"{unavailable_prefix}"
                f"GuardX Preparedness Assistant (deterministic fallback; language={language}): "
                "I can help with route precautions, first-aid basics, disaster drills, check-in planning, and SOS readiness."
                f"{ctx} Configure AI_PROVIDER=groq or gemini with a valid API key in backend/.env for live AI answers."
            )

        return AIResponse(
            content=text,
            provider="fallback",
            model="deterministic-rules-v1",
            used_fallback=True,
            confidence_note=reason,
            disclaimer=self.DISCLAIMER,
        )


ai_provider = GuardXAIProvider()
