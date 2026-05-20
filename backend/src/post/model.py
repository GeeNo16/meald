from datetime import datetime

from sqlalchemy import ForeignKey, LargeBinary, Text, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from src.auth.model import User
from src.dbconfig import Base


class Post(Base):
    __tablename__ = "post"

    id: Mapped[int] = mapped_column(primary_key=True)

    title: Mapped[str] = mapped_column(nullable=False)
    description: Mapped[str | None] = mapped_column(nullable=True)
    energy_value: Mapped[int | None] = mapped_column(nullable=True)
    picture: Mapped[bytes | None] = mapped_column(LargeBinary, nullable=True)

    # Trainer review fields
    trainer_comment: Mapped[str | None] = mapped_column(Text, nullable=True)
    trainer_grade: Mapped[int | None] = mapped_column(nullable=True)  # 1-5
    is_viewed: Mapped[bool] = mapped_column(nullable=False, default=False)

    user_id: Mapped[int] = mapped_column(
        ForeignKey("user.id", ondelete="CASCADE"), nullable=False
    )
    user: Mapped["User"] = relationship(
        "User",
        back_populates=None,
        passive_deletes=True,
        lazy="selectin",
    )

    created_at: Mapped[datetime] = mapped_column(
        nullable=False, default=func.now()
    )
    last_updated_at: Mapped[datetime] = mapped_column(
        nullable=False, default=func.now(), onupdate=func.now()
    )
