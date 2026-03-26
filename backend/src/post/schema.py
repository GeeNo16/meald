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


class PostRead(BaseModel):
    id: int
    title: str
    description: str | None
    energy_value: int | None

    model_config = ConfigDict(from_attributes=True)
