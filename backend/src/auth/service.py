from dataclasses import dataclass

from sqlalchemy.ext.asyncio import AsyncSession

from src.auth.repository import UserRepository
from src.auth.schema import UserCreate, UserRead, UserUpdate
from src.exceptions import (
    AccessDeniedError,
    ConflictError,
    ValidationError,
)

_MAX_IMAGE_SIZE = 10 * 1024 * 1024  # 10 MB
_ALLOWED_CONTENT_TYPES = {"image/jpeg", "image/png", "image/webp"}


@dataclass(frozen=True)
class CurrentUser:
    id: int
    role: str


class UserService:
    def __init__(self, session: AsyncSession) -> None:
        self.repo = UserRepository(session)

    async def create_user(self, data: UserCreate) -> int:
        if await self.repo.get_by_login(data.login):
            raise ConflictError("User with this login already exists")

        if data.role == "trainee" and data.trainer_id is not None:
            trainer = await self.repo.get_by_id(data.trainer_id)
            if trainer.role != "trainer":
                raise ValidationError(
                    "trainer_id must reference a trainer"
                )

        return await self.repo.create(data)

    async def get_user(
        self, user_id: int, current: CurrentUser
    ) -> UserRead:
        target = await self.repo.get_by_id(user_id)

        if current.id == user_id:
            return target

        if current.role == "trainer":
            trainees = await self.repo.get_trainees_by_trainer_id(
                current.id
            )
            if any(t.id == user_id for t in trainees):
                return target

        if current.role == "trainee":
            # A trainee may view their own trainer's profile
            if target.id == current.id or (
                target.trainer is not None
                and target.trainer.id == user_id
            ):
                return target

        raise AccessDeniedError("Access denied")

    async def update_user(
        self, user_id: int, data: UserUpdate, current: CurrentUser
    ) -> UserRead:
        if current.id != user_id:
            raise AccessDeniedError(
                "You can only update your own profile"
            )

        existing = await self.repo.get_by_id(user_id)

        if (
            data.model_dump(exclude_unset=True).get("trainer_id")
            is not None
        ):
            if existing.role == "trainer":
                raise ValidationError(
                    "Trainer cannot have a trainer_id"
                )

            trainer = await self.repo.get_by_id(data.trainer_id)  # type: ignore[arg-type]  # ty:ignore[invalid-argument-type]
            if trainer.role != "trainer":
                raise ValidationError(
                    "trainer_id must reference a trainer"
                )

        return await self.repo.update(user_id, data)

    async def delete_user(
        self, user_id: int, current: CurrentUser
    ) -> None:
        if current.id != user_id:
            raise AccessDeniedError(
                "You can only delete your own account"
            )

        trainees = await self.repo.get_trainees_by_trainer_id(user_id)
        if trainees:
            raise ValidationError(
                "Cannot delete a trainer who has active trainees"
            )

        await self.repo.delete(user_id)

    async def get_trainer_trainees(
        self, trainer_id: int, current: CurrentUser
    ) -> list[UserRead]:
        trainer = await self.repo.get_by_id(trainer_id)
        if trainer.role != "trainer":
            raise ValidationError("Requested user is not a trainer")

        if current.role == "trainer" and current.id != trainer_id:
            raise AccessDeniedError(
                "You can only view your own trainees"
            )

        return list(
            await self.repo.get_trainees_by_trainer_id(trainer_id)
        )

    def _validate_image(self, data: bytes, content_type: str) -> None:
        if content_type not in _ALLOWED_CONTENT_TYPES:
            raise ValidationError(
                f"Unsupported image type '{content_type}'. "
                f"Allowed: {', '.join(_ALLOWED_CONTENT_TYPES)}"
            )
        if len(data) > _MAX_IMAGE_SIZE:
            raise ValidationError("Image size exceeds the 10 MB limit")

    async def get_avatar(
        self, user_id: int, current: CurrentUser
    ) -> bytes:
        await self.get_user(user_id, current)
        return await self.repo.get_avatar(user_id)

    async def upload_avatar(
        self,
        user_id: int,
        data: bytes,
        content_type: str,
        current: CurrentUser,
    ) -> None:
        if current.id != user_id:
            raise AccessDeniedError(
                "You can only upload your own avatar"
            )
        self._validate_image(data, content_type)
        await self.repo.set_avatar(user_id, data)

    async def update_avatar(
        self,
        user_id: int,
        data: bytes,
        content_type: str,
        current: CurrentUser,
    ) -> None:
        await self.upload_avatar(user_id, data, content_type, current)

    async def delete_avatar(
        self, user_id: int, current: CurrentUser
    ) -> None:
        if current.id != user_id:
            raise AccessDeniedError(
                "You can only delete your own avatar"
            )
        await self.repo.delete_avatar(user_id)
