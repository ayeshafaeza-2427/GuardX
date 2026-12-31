from __future__ import annotations

import threading
import time
from collections import defaultdict, deque

from fastapi import HTTPException, Request, status

_LOCK = threading.Lock()
_BUCKETS: dict[str, deque[float]] = defaultdict(deque)


def check_rate_limit(key: str, *, max_requests: int = 10, window_seconds: int = 60) -> None:
    """In-memory sliding-window rate limiter for auth, OTP, and recovery endpoints."""
    now = time.monotonic()
    cutoff = now - window_seconds
    with _LOCK:
        dq = _BUCKETS[key]
        while dq and dq[0] <= cutoff:
            dq.popleft()
        if len(dq) >= max_requests:
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Too many requests. Please wait a moment and try again.",
            )
        dq.append(now)


def rate_limit_dependency(scope: str, *, max_requests: int = 15, window_seconds: int = 60):
    async def _dep(request: Request) -> None:
        client = request.client.host if request.client else "unknown"
        check_rate_limit(f"{scope}:{client}", max_requests=max_requests, window_seconds=window_seconds)

    return _dep


def reset_rate_limits() -> None:
    """Test helper to clear buckets between isolated test runs."""
    with _LOCK:
        _BUCKETS.clear()
