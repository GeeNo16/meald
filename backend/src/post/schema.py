from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class PostCreate(BaseModel):
    title: str = Field(min_length=1, max_length=50)
    description: str | None = Field(
        default=None, min_length=1, max_length=1000
    )
    energy_value: int | None = Field(default=None, gt=1)

    model_config = ConfigDict(extra="forbid")


class PostUpdate(BaseModel):
    title: str | None = Field(default=None, min_length=1, max_length=50)
    description: str | None = Field(
        default=None, min_length=1, max_length=1000
    )
    energy_value: int | None = Field(default=None, gt=1)

    model_config = ConfigDict(extra="forbid")


class TrainerReview(BaseModel):
    trainer_comment: str | None = Field(
        default=None, min_length=1, max_length=500
    )
    trainer_grade: int | None = Field(default=None, ge=1, le=5)

    model_config = ConfigDict(extra="forbid")


class PostAuthorShort(BaseModel):
    id: int
    name: str
    surname: str

    model_config = ConfigDict(from_attributes=True)


class PostRead(BaseModel):
    id: int
    title: str
    description: str | None
    energy_value: int | None
    trainer_comment: str | None
    trainer_grade: int | None
    is_viewed: bool
    user_id: int
    user: PostAuthorShort
    created_at: datetime
    last_updated_at: datetime

    model_config = ConfigDict(from_attributes=True)
