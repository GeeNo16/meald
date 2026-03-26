from collections.abc import AsyncGenerator
from contextlib import asynccontextmanager

from fastapi import FastAPI

from src.auth.route import auth_router, users_router
from src.dbconfig import create_database_if_not_exists, create_tables
from src.post.route import post_router


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator[None, None]:
    await create_database_if_not_exists()
    await create_tables()
    yield


app = FastAPI(title="Meald API", lifespan=lifespan)

app.include_router(auth_router)
app.include_router(users_router)
app.include_router(post_router)
