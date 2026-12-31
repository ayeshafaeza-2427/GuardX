"""Standalone GuardX background worker process.

Runs periodic overdue check-in evaluation and processes the retryable notification queue.
Usage:
    python -m app.worker
"""
from __future__ import annotations

import asyncio

from app.core.config import get_settings
from app.core.database import SessionLocal
from app.core.logging import logger
from app.services.notification_queue import evaluate_all_overdue_checkins, process_notification_queue


async def run_worker_once() -> dict:
    settings = get_settings()
    with SessionLocal() as db:
        is_sim = settings.NOTIFICATION_PROVIDER.lower().strip() == "simulated"
        chk = await evaluate_all_overdue_checkins(db, is_simulated=is_sim)
        q = await process_notification_queue(db)
        return {"checkins": chk, "queue": q}


async def run_worker_loop() -> None:
    settings = get_settings()
    interval = max(10, settings.CHECKIN_WORKER_INTERVAL_SECONDS)
    logger.info("GuardX background worker started (interval=%ss, notify=%s)", interval, settings.NOTIFICATION_PROVIDER)
    while True:
        try:
            summary = await run_worker_once()
            logger.info("Worker tick: %s", summary)
        except Exception as exc:
            logger.exception("Worker tick error: %s", exc)
        await asyncio.sleep(interval)


if __name__ == "__main__":
    asyncio.run(run_worker_loop())
