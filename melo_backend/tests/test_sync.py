from datetime import datetime, timezone
from fastapi.testclient import TestClient
from sqlmodel import Session, SQLModel, create_engine
from sqlmodel.pool import StaticPool
import pytest
from app.main import app
from app.db.database import get_session


@pytest.fixture(name="session")
def session_fixture():
    engine = create_engine(
        "sqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    SQLModel.metadata.create_all(engine)
    with Session(engine) as session:
        yield session


@pytest.fixture(name="client")
def client_fixture(session: Session):
    def get_session_override():
        return session

    app.dependency_overrides[get_session] = get_session_override
    client = TestClient(app)
    yield client
    app.dependency_overrides.clear()


def test_sync_status(client: TestClient):
    response = client.get("/api/v1/sync/status")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "ready"
    assert "total_playlists" in data
    assert "total_tracks" in data


def test_sync_push_valid(client: TestClient):
    payload = {
        "device_id": "test-device-123",
        "playlists": [
            {
                "name": "Road Trip Mix",
                "description": "Songs for long drives",
                "tracks": [
                    {
                        "track_uri": "content://media/audio/1",
                        "position": 0,
                        "title": "Highway Song",
                    },
                    {
                        "track_uri": "content://media/audio/2",
                        "position": 1,
                        "title": "Desert Cruiser",
                    },
                ],
            }
        ],
        "favorites": [
            {
                "track_uri": "content://media/audio/1",
                "track_title": "Highway Song",
            }
        ],
        "play_history": [
            {
                "track_uri": "content://media/audio/1",
                "track_title": "Highway Song",
                "played_at": datetime.now(timezone.utc).isoformat(),
                "completion_percentage": 1.0,
            }
        ],
    }

    response = client.post("/api/v1/sync/push", json=payload)
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "success"
    assert data["playlists_synced"] == 1
    assert data["favorites_synced"] == 1
    assert data["play_history_synced"] == 1


def test_sync_pull(client: TestClient):
    # Push first
    payload = {
        "playlists": [
            {
                "name": "Workout Mix",
                "description": "High energy",
                "tracks": [
                    {
                        "track_uri": "/music/upbeat.mp3",
                        "position": 0,
                        "title": "Upbeat Track",
                    }
                ],
            }
        ],
        "favorites": [],
        "play_history": [],
    }
    push_res = client.post("/api/v1/sync/push", json=payload)
    assert push_res.status_code == 200

    # Pull
    pull_res = client.get("/api/v1/sync/pull")
    assert pull_res.status_code == 200
    pull_data = pull_res.json()
    assert pull_data["status"] == "success"
    assert len(pull_data["playlists"]) >= 1
    assert pull_data["playlists"][0]["name"] == "Workout Mix"
    assert len(pull_data["playlists"][0]["tracks"]) == 1
    assert pull_data["playlists"][0]["tracks"][0]["title"] == "Upbeat Track"


def test_sync_push_malformed_payload(client: TestClient):
    # Missing required playlist name
    payload = {
        "playlists": [
            {
                "description": "No name",
                "tracks": [],
            }
        ]
    }
    response = client.post("/api/v1/sync/push", json=payload)
    assert response.status_code == 422
