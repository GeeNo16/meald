from sqlalchemy.ext.asyncio import AsyncSession

from src.auth.repository import UserRepository
from src.auth.service import CurrentUser
from src.exceptions import (
    AccessDeniedError,
    ValidationError,
)
from src.post.repository import PostRepository
from src.post.schema import PostCreate, PostRead, PostUpdate, TrainerReview

_MAX_IMAGE_SIZE = 10 * 1024 * 1024  # 10 MB
_ALLOWED_CONTENT_TYPES = {"image/jpeg", "image/png", "image/webp"}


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
        target = await self.post_repo.get_by_id(post_id)

        if current.role == "trainee":
            user_posts = await self.post_repo.get_all_by_user_id(current.id)
            if not any(p.id == post_id for p in user_posts):
                raise AccessDeniedError("Access denied")
            return target

        if current.role == "trainer":
            trainees = await self.user_repo.get_trainees_by_trainer_id(current.id)
            for trainee in trainees:
                trainee_posts = await self.post_repo.get_all_by_user_id(trainee.id)
                if any(p.id == post_id for p in trainee_posts):
                    await self.post_repo.mark_viewed(post_id)
                    return await self.post_repo.get_by_id(post_id)
            raise AccessDeniedError("Access denied")

        raise AccessDeniedError("Access denied")

    async def update_post(
        self, post_id: int, data: PostUpdate, current: CurrentUser
    ) -> PostRead:
        user_posts = await self.post_repo.get_all_by_user_id(current.id)
        if not any(p.id == post_id for p in user_posts):
            raise AccessDeniedError("Access denied")
        return await self.post_repo.update(post_id, data)

    async def delete_post(self, post_id: int, current: CurrentUser) -> None:
        user_posts = await self.post_repo.get_all_by_user_id(current.id)
        if not any(p.id == post_id for p in user_posts):
            raise AccessDeniedError("Access denied")
        await self.post_repo.delete(post_id)

    async def get_my_posts(self, current: CurrentUser) -> list[PostRead]:
        return list(await self.post_repo.get_all_by_user_id(current.id))

    async def get_trainee_posts(
        self, trainee_id: int, current: CurrentUser
    ) -> list[PostRead]:
        if current.role != "trainer":
            raise AccessDeniedError("Only trainers can view trainee posts")
        trainees = await self.user_repo.get_trainees_by_trainer_id(current.id)
        if not any(t.id == trainee_id for t in trainees):
            raise AccessDeniedError("Access denied")
        return list(await self.post_repo.get_all_by_user_id(trainee_id))

    async def review_post(
        self, post_id: int, data: TrainerReview, current: CurrentUser
    ) -> PostRead:
        if current.role != "trainer":
            raise AccessDeniedError("Only trainers can review posts")
        trainees = await self.user_repo.get_trainees_by_trainer_id(current.id)
        for trainee in trainees:
            posts = await self.post_repo.get_all_by_user_id(trainee.id)
            if any(p.id == post_id for p in posts):
                return await self.post_repo.set_trainer_review(post_id, data)
        raise AccessDeniedError("Access denied")

    def _check_post_owner(self, post_id: int, user_posts: list[PostRead]) -> None:
        if not any(p.id == post_id for p in user_posts):
            raise AccessDeniedError("Access denied")

    def _validate_image(self, data: bytes, content_type: str) -> None:
        if content_type not in _ALLOWED_CONTENT_TYPES:
            raise ValidationError(
                f"Unsupported image type '{content_type}'. "
                f"Allowed: {', '.join(_ALLOWED_CONTENT_TYPES)}"
            )
        if len(data) > _MAX_IMAGE_SIZE:
            raise ValidationError("Image size exceeds the 10 MB limit")

    async def get_post_picture(self, post_id: int, current: CurrentUser) -> bytes:
        await self.get_post(post_id, current)
        return await self.post_repo.get_picture(post_id)

    async def upload_post_picture(
        self, post_id: int, data: bytes, content_type: str, current: CurrentUser
    ) -> None:
        user_posts = await self.post_repo.get_all_by_user_id(current.id)
        self._check_post_owner(post_id, list(user_posts))
        self._validate_image(data, content_type)
        await self.post_repo.set_picture(post_id, data)

    async def update_post_picture(
        self, post_id: int, data: bytes, content_type: str, current: CurrentUser
    ) -> None:
        await self.upload_post_picture(post_id, data, content_type, current)

    async def delete_post_picture(self, post_id: int, current: CurrentUser) -> None:
        user_posts = await self.post_repo.get_all_by_user_id(current.id)
        self._check_post_owner(post_id, list(user_posts))
        await self.post_repo.delete_picture(post_id)
