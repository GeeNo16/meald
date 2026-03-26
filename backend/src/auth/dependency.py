from typing import Annotated

from fastapi import Depends, HTTPException, Request, status

from src.auth.service import CurrentUser, UserService
from src.auth.util import decode_access_token
from src.dbconfig import SessionDependency


async def get_current_user(request: Request) -> CurrentUser:
    token = request.cookies.get("access_token")
    if not token:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED)

    try:
        payload = decode_access_token(token)
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail=str(exc)
        ) from exc

    return CurrentUser(id=payload["user_id"], role=payload["role"])


async def get_user_service(session: SessionDependency) -> UserService:
    return UserService(session)


CurrentUserDependency = Annotated[
    CurrentUser, Depends(get_current_user)
]
UserServiceDependency = Annotated[
    UserService, Depends(get_user_service)
]
