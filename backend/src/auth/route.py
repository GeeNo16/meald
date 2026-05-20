from fastapi import (
    APIRouter,
    File,
    HTTPException,
    Response,
    UploadFile,
    status,
)

from src.auth.dependency import (
    CurrentUserDependency,
    UserServiceDependency,
)
from src.auth.schema import (
    LoginRequest,
    UserCreate,
    UserRead,
    UserUpdate,
)
from src.auth.service import CurrentUser
from src.auth.util import (
    create_access_token,
    hash_password,
    verify_password,
)
from src.exceptions import (
    AccessDeniedError,
    ConflictError,
    NotFoundError,
    ValidationError,
    handle_app_error,
)

auth_router = APIRouter(prefix="/api/auth", tags=["Auth"])
users_router = APIRouter(prefix="/api/users", tags=["Users"])


@users_router.get("/{user_id}", response_model=UserRead)
async def get_user(
    user_id: int,
    service: UserServiceDependency,
    current: CurrentUserDependency,
) -> UserRead:
    try:
        return await service.get_user(user_id, current)
    except (NotFoundError, AccessDeniedError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@users_router.patch("/{user_id}", response_model=UserRead)
async def update_user(
    user_id: int,
    data: UserUpdate,
    service: UserServiceDependency,
    current: CurrentUserDependency,
) -> UserRead:
    try:
        return await service.update_user(user_id, data, current)
    except (NotFoundError, AccessDeniedError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@users_router.delete(
    "/{user_id}", status_code=status.HTTP_204_NO_CONTENT
)
async def delete_user(
    user_id: int,
    service: UserServiceDependency,
    current: CurrentUserDependency,
) -> None:
    try:
        await service.delete_user(user_id, current)
    except (NotFoundError, AccessDeniedError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@users_router.get(
    "/{trainer_id}/trainees", response_model=list[UserRead]
)
async def get_trainer_trainees(
    trainer_id: int,
    service: UserServiceDependency,
    current: CurrentUserDependency,
) -> list[UserRead]:
    try:
        return await service.get_trainer_trainees(trainer_id, current)
    except (NotFoundError, AccessDeniedError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@users_router.get("/{user_id}/avatar")
async def get_avatar(
    user_id: int,
    service: UserServiceDependency,
    current: CurrentUserDependency,
) -> Response:
    try:
        data = await service.get_avatar(user_id, current)
        return Response(content=data, media_type="image/jpeg")
    except (NotFoundError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc


@users_router.post(
    "/{user_id}/avatar", status_code=status.HTTP_201_CREATED
)
async def upload_avatar(
    user_id: int,
    service: UserServiceDependency,
    current: CurrentUserDependency,
    file: UploadFile = File(...),
) -> dict:
    try:
        data = await file.read()
        content_type = file.content_type or "application/octet-stream"
        await service.upload_avatar(
            user_id, data, content_type, current
        )
        return {"message": "Avatar uploaded"}
    except (NotFoundError, AccessDeniedError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@users_router.put("/{user_id}/avatar")
async def update_avatar(
    user_id: int,
    service: UserServiceDependency,
    current: CurrentUserDependency,
    file: UploadFile = File(...),
) -> dict:
    try:
        data = await file.read()
        content_type = file.content_type or "application/octet-stream"
        await service.update_avatar(
            user_id, data, content_type, current
        )
        return {"message": "Avatar updated"}
    except (NotFoundError, AccessDeniedError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@users_router.delete(
    "/{user_id}/avatar", status_code=status.HTTP_204_NO_CONTENT
)
async def delete_avatar(
    user_id: int,
    service: UserServiceDependency,
    current: CurrentUserDependency,
) -> None:
    try:
        await service.delete_avatar(user_id, current)
    except (NotFoundError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc


@auth_router.post("/register", status_code=status.HTTP_201_CREATED)
async def register(
    data: UserCreate, service: UserServiceDependency
) -> int:
    data.password = hash_password(data.password)
    try:
        return await service.create_user(data)
    except (ConflictError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@auth_router.post("/login", response_model=UserRead)
async def login(
    body: LoginRequest,
    response: Response,
    service: UserServiceDependency,
) -> UserRead:
    user = await service.repo.get_by_login(body.login)

    if not user or not verify_password(body.password, user.password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Неверный логин или пароль",
        )

    token = create_access_token({"user_id": user.id, "role": user.role})
    response.set_cookie(
        key="access_token",
        value=token,
        httponly=True,
        path="/",
        samesite="lax",
    )

    current = CurrentUser(id=user.id, role=user.role)
    return await service.get_user(user.id, current)


@auth_router.get("/me", response_model=UserRead)
async def get_me(
    current: CurrentUserDependency,
    service: UserServiceDependency,
) -> UserRead:
    try:
        return await service.get_user(current.id, current)
    except (NotFoundError, AccessDeniedError) as exc:
        raise handle_app_error(exc) from exc


@auth_router.post("/logout")
async def logout(response: Response) -> dict:
    response.delete_cookie(
        key="access_token",
        path="/",
        samesite="lax",
    )
    return {"message": "Logged out"}
