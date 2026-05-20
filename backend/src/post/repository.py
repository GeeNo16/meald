from collections.abc import Sequence

from sqlalchemy import delete, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from src.exceptions import NotFoundError
from src.post.model import Post
from src.post.schema import PostCreate, PostRead, PostUpdate, TrainerReview


class PostRepository:
    def __init__(self, session: AsyncSession) -> None:
        self.session = session

    async def create(self, data: PostCreate, user_id: int) -> int:
        post = Post(**data.model_dump(), user_id=user_id)
        self.session.add(post)
        await self.session.commit()
        await self.session.refresh(post)
        return post.id

    async def get_by_id(self, post_id: int) -> PostRead:
        result = await self.session.execute(
            select(Post).where(Post.id == post_id)
        )
        post = result.scalar_one_or_none()
        if post is None:
            raise NotFoundError(f"Post with id={post_id} not found")
        return PostRead.model_validate(post)

    async def update(self, post_id: int, data: PostUpdate) -> PostRead:
        values = data.model_dump(exclude_unset=True)
        if not values:
            raise ValueError("No fields provided for update")

        stmt = (
            update(Post)
            .where(Post.id == post_id)
            .values(**values)
            .returning(Post.id)
        )
        result = await self.session.execute(stmt)
        updated_id = result.scalar_one_or_none()

        if updated_id is None:
            raise NotFoundError(f"Post with id={post_id} not found")

        await self.session.commit()
        return await self.get_by_id(post_id)

    async def delete(self, post_id: int) -> None:
        stmt = delete(Post).where(Post.id == post_id).returning(Post.id)
        result = await self.session.execute(stmt)
        if result.scalar_one_or_none() is None:
            raise NotFoundError(f"Post with id={post_id} not found")
        await self.session.commit()

    async def get_all_by_user_id(
        self, user_id: int
    ) -> Sequence[PostRead]:
        result = await self.session.execute(
            select(Post).where(Post.user_id == user_id)
        )
        return [
            PostRead.model_validate(p) for p in result.scalars().all()
        ]

    async def get_picture(self, post_id: int) -> bytes:
        result = await self.session.execute(
            select(Post.picture).where(Post.id == post_id)
        )
        row = result.one_or_none()
        if row is None:
            raise NotFoundError(f"Post with id={post_id} not found")
        if row.picture is None:
            raise NotFoundError(f"Post with id={post_id} has no picture")
        return row.picture

    async def set_picture(self, post_id: int, data: bytes) -> None:
        stmt = (
            update(Post)
            .where(Post.id == post_id)
            .values(picture=data)
            .returning(Post.id)
        )
        result = await self.session.execute(stmt)
        if result.scalar_one_or_none() is None:
            raise NotFoundError(f"Post with id={post_id} not found")
        await self.session.commit()

    async def delete_picture(self, post_id: int) -> None:
        stmt = (
            update(Post)
            .where(Post.id == post_id)
            .values(picture=None)
            .returning(Post.id)
        )
        result = await self.session.execute(stmt)
        if result.scalar_one_or_none() is None:
            raise NotFoundError(f"Post with id={post_id} not found")
        await self.session.commit()

    async def set_trainer_review(
        self, post_id: int, data: TrainerReview
    ) -> PostRead:
        values = {k: v for k, v in data.model_dump().items() if v is not None}
        stmt = (
            update(Post)
            .where(Post.id == post_id)
            .values(**values)
            .returning(Post.id)
        )
        result = await self.session.execute(stmt)
        if result.scalar_one_or_none() is None:
            raise NotFoundError(f"Post with id={post_id} not found")
        await self.session.commit()
        return await self.get_by_id(post_id)

    async def mark_viewed(self, post_id: int) -> None:
        stmt = (
            update(Post)
            .where(Post.id == post_id)
            .values(is_viewed=True)
        )
        await self.session.execute(stmt)
        await self.session.commit()

    async def get_all_by_trainer_id(
        self, trainer_id: int, trainee_ids: list[int]
    ) -> Sequence[PostRead]:
        if not trainee_ids:
            return []
        result = await self.session.execute(
            select(Post).where(Post.user_id.in_(trainee_ids)).order_by(Post.created_at.desc())
        )
        return [PostRead.model_validate(p) for p in result.scalars().all()]

