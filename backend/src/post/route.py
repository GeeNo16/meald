from fastapi import APIRouter, File, UploadFile, status
from fastapi.responses import Response

from src.auth.dependency import CurrentUserDependency
from src.exceptions import (
    AccessDeniedError,
    NotFoundError,
    ValidationError,
    handle_app_error,
)
from src.post.dependency import PostServiceDependency
from src.post.schema import (
    PostCreate,
    PostRead,
    PostUpdate,
    TrainerReview,
)

post_router = APIRouter(prefix="/api/posts", tags=["Posts"])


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


@post_router.get("/trainee/{trainee_id}", response_model=list[PostRead])
async def get_trainee_posts(
    trainee_id: int,
    service: PostServiceDependency,
    current: CurrentUserDependency,
) -> list[PostRead]:
    try:
        return await service.get_trainee_posts(trainee_id, current)
    except (NotFoundError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc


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


@post_router.post("/{post_id}/review", response_model=PostRead)
async def review_post(
    post_id: int,
    data: TrainerReview,
    service: PostServiceDependency,
    current: CurrentUserDependency,
) -> PostRead:
    try:
        return await service.review_post(post_id, data, current)
    except (NotFoundError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc


@post_router.get("/{post_id}/picture")
async def get_post_picture(
    post_id: int,
    service: PostServiceDependency,
    current: CurrentUserDependency,
) -> Response:
    try:
        data = await service.get_post_picture(post_id, current)
        return Response(content=data, media_type="image/jpeg")
    except (NotFoundError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc


@post_router.post(
    "/{post_id}/picture", status_code=status.HTTP_201_CREATED
)
async def upload_post_picture(
    post_id: int,
    service: PostServiceDependency,
    current: CurrentUserDependency,
    file: UploadFile = File(...),
) -> dict:
    try:
        data = await file.read()
        content_type = file.content_type or "application/octet-stream"
        await service.upload_post_picture(
            post_id, data, content_type, current
        )
        return {"message": "Picture uploaded"}
    except (NotFoundError, AccessDeniedError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@post_router.put("/{post_id}/picture")
async def update_post_picture(
    post_id: int,
    service: PostServiceDependency,
    current: CurrentUserDependency,
    file: UploadFile = File(...),
) -> dict:
    try:
        data = await file.read()
        content_type = file.content_type or "application/octet-stream"
        await service.update_post_picture(
            post_id, data, content_type, current
        )
        return {"message": "Picture updated"}
    except (NotFoundError, AccessDeniedError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@post_router.delete(
    "/{post_id}/picture", status_code=status.HTTP_204_NO_CONTENT
)
async def delete_post_picture(
    post_id: int,
    service: PostServiceDependency,
    current: CurrentUserDependency,
) -> None:
    try:
        await service.delete_post_picture(post_id, current)
    except (NotFoundError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc
