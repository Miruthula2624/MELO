import pytest
from fastapi.testclient import TestClient
from sqlmodel import SQLModel, Session, create_engine, select, inspect
from sqlmodel.pool import StaticPool

from app.main import app
from app.db.models import Artist, Album, Track, Playlist, PlaylistTrackLink

# Create Test Client for FastAPI
client = TestClient(app)


@pytest.fixture(name="session")
def session_fixture():
    """Create an in-memory SQLite database session for testing."""
    engine = create_engine(
        "sqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    SQLModel.metadata.create_all(engine)
    with Session(engine) as session:
        yield session


def test_fastapi_app_starts_and_health_check():
    """Verify that the FastAPI application starts and GET /health returns 200 OK with correct status payload."""
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "healthy"}


def test_database_tables_creation(session: Session):
    """Verify that SQLite database initializes successfully and all required tables are created."""
    inspector = inspect(session.bind)
    tables = inspector.get_table_names()

    expected_tables = {"artists", "albums", "tracks", "playlists", "playlist_tracks"}
    for table in expected_tables:
        assert table in tables, f"Expected table '{table}' was not created in database."


def test_model_crud_operations(session: Session):
    """Verify basic CRUD operations for Artist, Album, Track, Playlist, and PlaylistTrackLink models."""
    # 1. Create Artist
    artist = Artist(name="Test Artist", bio="Test Bio", image_path="/images/artist.jpg")
    session.add(artist)
    session.commit()
    session.refresh(artist)
    assert artist.id is not None
    assert artist.name == "Test Artist"

    # 2. Create Album
    album = Album(
        title="Test Album", release_year=2024, cover_art_path="/covers/album.jpg", artist_id=artist.id
    )
    session.add(album)
    session.commit()
    session.refresh(album)
    assert album.id is not None
    assert album.artist_id == artist.id

    # 3. Create Track
    track = Track(
        title="Test Track",
        track_number=1,
        duration=180.5,
        file_path="/music/test_track.mp3",
        format="mp3",
        bitrate=320,
        album_id=album.id,
        artist_id=artist.id,
    )
    session.add(track)
    session.commit()
    session.refresh(track)
    assert track.id is not None
    assert track.title == "Test Track"

    # 4. Create Playlist
    playlist = Playlist(name="Test Playlist", description="My Favorites")
    session.add(playlist)
    session.commit()
    session.refresh(playlist)
    assert playlist.id is not None

    # 5. Create PlaylistTrackLink
    link = PlaylistTrackLink(playlist_id=playlist.id, track_id=track.id, position=1)
    session.add(link)
    session.commit()

    # Read / Query test
    queried_track = session.exec(select(Track).where(Track.id == track.id)).first()
    assert queried_track is not None
    assert queried_track.title == "Test Track"

    # Relationship test
    session.refresh(playlist)
    assert len(playlist.tracks) == 1
    assert playlist.tracks[0].title == "Test Track"

    # Update test
    queried_track.title = "Updated Track Title"
    session.add(queried_track)
    session.commit()
    session.refresh(queried_track)
    assert queried_track.title == "Updated Track Title"

    # Delete link test
    session.delete(link)
    session.commit()
    
    deleted_link = session.exec(
        select(PlaylistTrackLink).where(
            PlaylistTrackLink.playlist_id == playlist.id,
            PlaylistTrackLink.track_id == track.id,
        )
    ).first()
    assert deleted_link is None

    # Delete track test
    session.delete(queried_track)
    session.commit()
    deleted_track = session.exec(select(Track).where(Track.id == track.id)).first()
    assert deleted_track is None
