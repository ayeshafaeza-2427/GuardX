from __future__ import annotations

from typing import Generic, TypeVar

from sqlalchemy import select
from sqlalchemy.orm import Session

ModelT = TypeVar("ModelT")


class BaseRepository(Generic[ModelT]):
    """Generic SQLAlchemy repository base ready for Phase 2 concrete domain repos."""

    def __init__(self, db: Session, model: type[ModelT]):
        self.db = db
        self.model = model

    def get_by_id(self, entity_id: str) -> ModelT | None:
        return self.db.get(self.model, entity_id)

    def list_all(self, limit: int = 100) -> list[ModelT]:
        stmt = select(self.model).limit(limit)
        return list(self.db.scalars(stmt).all())

    def add(self, entity: ModelT) -> ModelT:
        self.db.add(entity)
        self.db.commit()
        self.db.refresh(entity)
        return entity

    def delete(self, entity: ModelT) -> None:
        self.db.delete(entity)
        self.db.commit()
