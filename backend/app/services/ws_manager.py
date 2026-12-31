from __future__ import annotations

from collections import defaultdict

from fastapi import WebSocket


class ConnectionManager:
    """In-memory WebSocket channel broadcaster for real-time SOS & location updates."""

    def __init__(self) -> None:
        self._channels: dict[str, set[WebSocket]] = defaultdict(set)

    async def connect(self, channel: str, websocket: WebSocket) -> None:
        await websocket.accept()
        self._channels[channel].add(websocket)

    def disconnect(self, channel: str, websocket: WebSocket) -> None:
        conns = self._channels.get(channel)
        if conns:
            conns.discard(websocket)
            if not conns:
                self._channels.pop(channel, None)

    async def broadcast(self, channel: str, payload: dict) -> None:
        conns = list(self._channels.get(channel, ()))
        dead: list[WebSocket] = []
        for ws in conns:
            try:
                await ws.send_json(payload)
            except Exception:
                dead.append(ws)
        for ws in dead:
            self.disconnect(channel, ws)


ws_manager = ConnectionManager()
