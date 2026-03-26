from fastapi import APIRouter, HTTPException, Response, status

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

auth_router = APIRouter(prefix="/auth", tags=["Auth"])
users_router = APIRouter(prefix="/users", tags=["Users"])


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


@auth_router.post("/register", status_code=status.HTTP_201_CREATED)
async def register(
    data: UserCreate, service: UserServiceDependency
) -> int:
    data.password = hash_password(data.password)
    try:
        return await service.create_user(data)
    except (ConflictError, ValidationError) as exc:
        raise handle_app_error(exc) from exc


@auth_router.post("/login")
async def login(
    body: LoginRequest,
    response: Response,
    service: UserServiceDependency,
) -> dict:
    user = await service.repo.get_by_login(body.login)

    if not user or not verify_password(body.password, user.password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid credentials",
        )

    token = create_access_token({"user_id": user.id, "role": user.role})
    response.set_cookie(
        key="access_token", value=token, httponly=True, samesite="lax"
    )

    return {"message": "Logged in"}
