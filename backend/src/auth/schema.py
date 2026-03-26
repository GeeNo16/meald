from datetime import datetime
from typing import Literal

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    field_validator,
    model_validator,
)

Roles = Literal["trainer", "trainee"]


class UserBase(BaseModel):
    role: Roles

    login: str = Field(
        min_length=3,
        max_length=32,
        pattern=r"^[a-zA-Z0-9_]+$",
        description="Latin letters, digits, and underscores only",
    )

    name: str = Field(min_length=1, max_length=50)
    surname: str = Field(min_length=1, max_length=50)

    age: int | None = Field(default=None, ge=10, le=100)
    weight: int | None = Field(default=None, ge=30, le=300)
    height: int | None = Field(default=None, ge=100, le=250)

    trainer_id: int | None = Field(default=None, ge=1)

    model_config = ConfigDict(extra="forbid")


class UserCreate(UserBase):
    password: str = Field(min_length=8, max_length=128)

    @field_validator("password")
    @classmethod
    def validate_password_strength(cls, v: str) -> str:
        if v.isdigit() or v.isalpha():
            raise ValueError(
                "Password must contain both letters and numbers"
            )
        return v

    @model_validator(mode="after")
    def validate_role_constraints(self) -> "UserCreate":
        if self.role == "trainer":
            if any([self.weight, self.height, self.trainer_id]):
                raise ValueError(
                    "Trainer cannot have weight, height, or trainer_id"
                )
        elif self.role == "trainee":
            if self.trainer_id is None:
                raise ValueError("Trainee must provide a trainer_id")
        return self


class UserUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=50)
    surname: str | None = Field(
        default=None, min_length=1, max_length=50
    )

    age: int | None = Field(default=None, ge=10, le=100)
    weight: int | None = Field(default=None, ge=30, le=300)
    height: int | None = Field(default=None, ge=100, le=250)

    password: str | None = Field(
        default=None, min_length=8, max_length=128
    )
    trainer_id: int | None = Field(default=None, ge=1)

    model_config = ConfigDict(extra="forbid")


class LoginRequest(BaseModel):
    login: str
    password: str


class TrainerShort(BaseModel):
    id: int
    name: str
    surname: str

    model_config = ConfigDict(from_attributes=True)


class UserRead(BaseModel):
    id: int
    role: Roles

    login: str
    name: str
    surname: str

    age: int | None
    weight: int | None
    height: int | None

    trainer: TrainerShort | None

    created_at: datetime
    last_updated_at: datetime

    model_config = ConfigDict(from_attributes=True)
