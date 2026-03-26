from sqlalchemy.ext.asyncio import AsyncSession

from src.auth.repository import UserRepository
from src.auth.service import CurrentUser
from src.exceptions import (
    AccessDeniedError,
    ValidationError,
)
from src.post.repository import PostRepository
from src.post.schema import PostCreate, PostRead, PostUpdate


class PostService:
    def __init__(self, session: AsyncSession) -> None:
        self.post_repo = PostRepository(session)
        self.user_repo = UserRepository(session)

    async def create_post(
        self, data: PostCreate, current: CurrentUser
    ) -> int:
        if current.role != "trainee":
            raise ValidationError("Only trainees can create posts")
        return await self.post_repo.create(data, user_id=current.id)

    async def get_post(
        self, post_id: int, current: CurrentUser
    ) -> PostRead:
        # Raises NotFoundError if the post does not exist at all
        target = await self.post_repo.get_by_id(post_id)

        if current.role == "trainee":
            user_posts = await self.post_repo.get_all_by_user_id(
                current.id
            )
            if not any(p.id == post_id for p in user_posts):
                raise AccessDeniedError("Access denied")
            return target

        if current.role == "trainer":
            trainees = await self.user_repo.get_trainees_by_trainer_id(
                current.id
            )
            for trainee in trainees:
                trainee_posts = await self.post_repo.get_all_by_user_id(
                    trainee.id
                )
                if any(p.id == post_id for p in trainee_posts):
                    return target
            raise AccessDeniedError("Access denied")

        raise AccessDeniedError("Access denied")

    async def update_post(
        self, post_id: int, data: PostUpdate, current: CurrentUser
    ) -> PostRead:
        user_posts = await self.post_repo.get_all_by_user_id(current.id)
        if not any(p.id == post_id for p in user_posts):
            raise AccessDeniedError("Access denied")
        return await self.post_repo.update(post_id, data)

    async def delete_post(
        self, post_id: int, current: CurrentUser
    ) -> None:
        user_posts = await self.post_repo.get_all_by_user_id(current.id)
        if not any(p.id == post_id for p in user_posts):
            raise AccessDeniedError("Access denied")
        await self.post_repo.delete(post_id)

    async def get_my_posts(
        self, current: CurrentUser
    ) -> list[PostRead]:
        return list(await self.post_repo.get_all_by_user_id(current.id))
