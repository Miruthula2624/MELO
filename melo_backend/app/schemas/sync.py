from datetime import datetime, timezone
from typing import List, Optional
from pydantic import BaseModel, Field


class TrackSyncPayload(BaseModel):
    title: str
    uri_path: str
    artist_name: Optional[str] = None
    album_title: Optional[str] = None
    duration_ms: Optional[int] = None
    track_number: Optional[int] = None


class PlaylistTrackSyncPayload(BaseModel):
    track_uri: str
    position: int = Field(default=0, ge=0)
    title: Optional[str] = None


class PlaylistSyncPayload(BaseModel):
    name: str = Field(min_length=1)
    description: Optional[str] = None
    tracks: List[PlaylistTrackSyncPayload] = Field(default_factory=list)
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None


class FavoriteSyncPayload(BaseModel):
    track_uri: str = Field(min_length=1)
    track_title: Optional[str] = None
    created_at: Optional[datetime] = None


class PlayHistorySyncPayload(BaseModel):
    track_uri: str = Field(min_length=1)
    track_title: Optional[str] = None
    played_at: datetime
    completion_percentage: float = Field(default=1.0, ge=0.0, le=1.0)


class SyncPushRequest(BaseModel):
    device_id: Optional[str] = None
    playlists: List[PlaylistSyncPayload] = Field(default_factory=list)
    favorites: List[FavoriteSyncPayload] = Field(default_factory=list)
    play_history: List[PlayHistorySyncPayload] = Field(default_factory=list)
    timestamp: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))


class SyncPushResponse(BaseModel):
    status: str = "success"
    playlists_synced: int
    favorites_synced: int
    play_history_synced: int
    timestamp: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))


class SyncPullResponse(BaseModel):
    status: str = "success"
    playlists: List[PlaylistSyncPayload]
    favorites: List[FavoriteSyncPayload]
    total_tracks_synced: int
    timestamp: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))


class SyncStatusResponse(BaseModel):
    status: str = "ready"
    service: str = "MELO Sync Service"
    version: str
    total_playlists: int
    total_tracks: int
    timestamp: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
