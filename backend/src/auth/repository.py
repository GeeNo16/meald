from collections.abc import Sequence

from sqlalchemy import delete, select, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from src.auth.model import User
from src.auth.schema import UserCreate, UserRead, UserUpdate
from src.exceptions import NotFoundError


class UserRepository:
    def __init__(self, session: AsyncSession) -> None:
        self.session = session

    async def create(self, data: UserCreate) -> int:
        user = User(**data.model_dump())
        self.session.add(user)
        await self.session.commit()
        await self.session.refresh(user)
        return user.id

    async def get_by_id(self, user_id: int) -> UserRead:
        result = await self.session.execute(
            select(User)
            .options(selectinload(User.trainer))
            .where(User.id == user_id)
        )
        user = result.scalar_one_or_none()
        if user is None:
            raise NotFoundError(f"User with id={user_id} not found")
        return UserRead.model_validate(user)

    async def update(self, user_id: int, data: UserUpdate) -> UserRead:
        values = data.model_dump(exclude_unset=True)
        if not values:
            raise ValueError("No fields provided for update")

        stmt = (
            update(User)
            .where(User.id == user_id)
            .values(**values)
            .returning(User.id)
        )
        result = await self.session.execute(stmt)
        updated_id = result.scalar_one_or_none()

        if updated_id is None:
            raise NotFoundError(f"User with id={user_id} not found")

        await self.session.commit()

        # Re-fetch with relationships to build a complete UserRead
        return await self.get_by_id(user_id)

    async def delete(self, user_id: int) -> None:
        stmt = delete(User).where(User.id == user_id).returning(User.id)
        result = await self.session.execute(stmt)
        deleted_id = result.scalar_one_or_none()

        if deleted_id is None:
            raise NotFoundError(f"User with id={user_id} not found")

        await self.session.commit()

    async def get_by_login(self, login: str) -> User | None:
        result = await self.session.execute(
            select(User).where(User.login == login)
        )
        return result.scalar_one_or_none()

    async def get_trainees_by_trainer_id(
        self, trainer_id: int
    ) -> Sequence[UserRead]:
        result = await self.session.execute(
            select(User)
            .where(User.trainer_id == trainer_id)
            .options(selectinload(User.trainer))
        )
        return [
            UserRead.model_validate(u) for u in result.scalars().all()
        ]

    async def get_avatar(self, user_id: int) -> bytes:
        result = await self.session.execute(
            select(User.avatar).where(User.id == user_id)
        )
        row = result.one_or_none()
        if row is None:
            raise NotFoundError(f"User with id={user_id} not found")
        if row.avatar is None:
            raise NotFoundError(f"User with id={user_id} has no avatar")
        return row.avatar

    async def set_avatar(self, user_id: int, data: bytes) -> None:
        stmt = (
            update(User)
            .where(User.id == user_id)
            .values(avatar=data)
            .returning(User.id)
        )
        result = await self.session.execute(stmt)
        if result.scalar_one_or_none() is None:
            raise NotFoundError(f"User with id={user_id} not found")
        await self.session.commit()

    async def delete_avatar(self, user_id: int) -> None:
        stmt = (
            update(User)
            .where(User.id == user_id)
            .values(avatar=None)
            .returning(User.id)
        )
        result = await self.session.execute(stmt)
        if result.scalar_one_or_none() is None:
            raise NotFoundError(f"User with id={user_id} not found")
        await self.session.commit()
