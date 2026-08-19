from typing import Generator
from sqlmodel import SQLModel, Session, create_engine
from app.core.config import settings

# Import models so SQLModel metadata registers all tables
from app.db.models import Artist, Album, Track, Playlist, PlaylistTrackLink  # noqa: F401

connect_args = {"check_same_thread": False}
engine = create_engine(settings.DATABASE_URL, connect_args=connect_args, echo=False)


def create_db_and_tables() -> None:
    """Initialize database tables according to SQLModel metadata."""
    SQLModel.metadata.create_all(engine)


def get_session() -> Generator[Session, None, None]:
    """Dependency generator for database sessions."""
    with Session(engine) as session:
        yield session
