from collections.abc import Sequence

from sqlalchemy import delete, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from src.exceptions import NotFoundError
from src.post.model import Post
from src.post.schema import PostCreate, PostRead, PostUpdate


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
