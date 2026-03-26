from fastapi import HTTPException, status


class AppError(Exception):
    """Base application exception."""


class NotFoundError(AppError):
    """Raised when a requested resource does not exist."""


class AccessDeniedError(AppError):
    """Raised when the caller lacks permission for the action."""


class ConflictError(AppError):
    """Raised when an operation conflicts with existing state."""


class ValidationError(AppError):
    """Raised when domain-level validation fails."""


def handle_app_error(exc: Exception) -> HTTPException:
    if isinstance(exc, NotFoundError):
        return HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)
        )
    if isinstance(exc, AccessDeniedError):
        return HTTPException(
            status_code=status.HTTP_403_FORBIDDEN, detail=str(exc)
        )
    if isinstance(exc, ValidationError):
        return HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)
        )
    return HTTPException(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR
    )
