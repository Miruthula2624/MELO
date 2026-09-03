from contextlib import asynccontextmanager
from fastapi import FastAPI, status
from app.core.config import settings
from app.db.database import create_db_and_tables
from app.api.v1.sync import router as sync_router


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Lifespan context manager to handle application startup and shutdown events."""
    create_db_and_tables()
    yield


app = FastAPI(
    title=settings.PROJECT_NAME,
    version=settings.VERSION,
    lifespan=lifespan,
)

app.include_router(sync_router)


@app.get("/health", status_code=status.HTTP_200_OK)
def health_check() -> dict:
    """Health check endpoint returning application status."""
    return {"status": "healthy"}

