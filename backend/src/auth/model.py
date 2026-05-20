from datetime import datetime

from sqlalchemy import (
    CheckConstraint,
    Enum,
    ForeignKey,
    LargeBinary,
    func,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from src.auth.schema import Roles
from src.dbconfig import Base


class User(Base):
    __tablename__ = "user"

    id: Mapped[int] = mapped_column(primary_key=True)

    role: Mapped[Roles] = mapped_column(
        Enum("trainee", "trainer", name="role_enum"), nullable=False
    )

    login: Mapped[str] = mapped_column(nullable=False, unique=True)
    password: Mapped[str] = mapped_column(nullable=False)

    name: Mapped[str] = mapped_column(nullable=False)
    surname: Mapped[str] = mapped_column(nullable=False)

    age: Mapped[int | None] = mapped_column(nullable=True)
    weight: Mapped[int | None] = mapped_column(nullable=True)
    height: Mapped[int | None] = mapped_column(nullable=True)

    avatar: Mapped[bytes | None] = mapped_column(
        LargeBinary, nullable=True
    )

    trainer_id: Mapped[int | None] = mapped_column(
        ForeignKey("user.id", ondelete="SET NULL"), nullable=True
    )
    trainer: Mapped["User | None"] = relationship(
        "User",
        remote_side="User.id",
        backref="trainees",
        passive_deletes=True,
        lazy="selectin",
    )

    created_at: Mapped[datetime] = mapped_column(
        nullable=False, default=func.now()
    )
    last_updated_at: Mapped[datetime] = mapped_column(
        nullable=False, default=func.now(), onupdate=func.now()
    )

    __table_args__ = (
        CheckConstraint(
            "role != 'trainer' OR (weight IS NULL AND height IS NULL AND trainer_id IS NULL)",
            name="trainer_fields_must_be_null",
        ),
        CheckConstraint(
            "role != 'trainee' OR trainer_id IS NOT NULL",
            name="trainee_must_have_trainer",
        ),
    )
