from fastapi import APIRouter, status

from src.auth.dependency import CurrentUserDependency
from src.exceptions import (
    AccessDeniedError,
    NotFoundError,
    ValidationError,
    handle_app_error,
)
from src.post.dependency import PostServiceDependency
from src.post.schema import PostCreate, PostRead, PostUpdate

post_router = APIRouter(prefix="/posts", tags=["Posts"])


@post_router.post("/", status_code=status.HTTP_201_CREATED)
async def create_post(
    data: PostCreate,
    service: PostServiceDependency,
    current: CurrentUserDependency,
) -> int:
    try:
        return await service.create_post(data, current)
    except (ValidationError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc


@post_router.get("/me", response_model=list[PostRead])
async def get_my_posts(
    service: PostServiceDependency,
    current: CurrentUserDependency,
) -> list[PostRead]:
    return await service.get_my_posts(current)


@post_router.get("/{post_id}", response_model=PostRead)
async def get_post(
    post_id: int,
    service: PostServiceDependency,
    current: CurrentUserDependency,
) -> PostRead:
    try:
        return await service.get_post(post_id, current)
    except (NotFoundError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc


@post_router.patch("/{post_id}", response_model=PostRead)
async def update_post(
    post_id: int,
    data: PostUpdate,
    service: PostServiceDependency,
    current: CurrentUserDependency,
) -> PostRead:
    try:
        return await service.update_post(post_id, data, current)
    except (NotFoundError, AccessDeniedError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@post_router.delete(
    "/{post_id}", status_code=status.HTTP_204_NO_CONTENT
)
async def delete_post(
    post_id: int,
    service: PostServiceDependency,
    current: CurrentUserDependency,
) -> None:
    try:
        await service.delete_post(post_id, current)
    except (NotFoundError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc
