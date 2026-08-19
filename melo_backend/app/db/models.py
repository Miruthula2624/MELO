from datetime import datetime, timezone
from typing import List, Optional
from sqlmodel import Field, Relationship, SQLModel

class PlaylistTrackLink(SQLModel, table=True):
    __tablename__ = "playlist_tracks"
    
    playlist_id: Optional[int] = Field(
        default=None, foreign_key="playlists.id", primary_key=True
    )
    track_id: Optional[int] = Field(
        default=None, foreign_key="tracks.id", primary_key=True
    )
    position: int = Field(default=0)


class Artist(SQLModel, table=True):
    __tablename__ = "artists"
    
    id: Optional[int] = Field(default=None, primary_key=True)
    name: str = Field(index=True)
    bio: Optional[str] = None
    image_path: Optional[str] = None

    albums: List["Album"] = Relationship(back_populates="artist")
    tracks: List["Track"] = Relationship(back_populates="artist")


class Album(SQLModel, table=True):
    __tablename__ = "albums"
    
    id: Optional[int] = Field(default=None, primary_key=True)
    title: str = Field(index=True)
    release_year: Optional[int] = None
    cover_art_path: Optional[str] = None
    artist_id: Optional[int] = Field(default=None, foreign_key="artists.id")

    artist: Optional[Artist] = Relationship(back_populates="albums")
    tracks: List["Track"] = Relationship(back_populates="album")


class Track(SQLModel, table=True):
    __tablename__ = "tracks"
    
    id: Optional[int] = Field(default=None, primary_key=True)
    title: str = Field(index=True)
    track_number: Optional[int] = None
    duration: Optional[float] = None
    file_path: str = Field(unique=True, index=True)
    format: Optional[str] = None
    bitrate: Optional[int] = None
    album_id: Optional[int] = Field(default=None, foreign_key="albums.id")
    artist_id: Optional[int] = Field(default=None, foreign_key="artists.id")

    album: Optional[Album] = Relationship(back_populates="tracks")
    artist: Optional[Artist] = Relationship(back_populates="tracks")
    playlists: List["Playlist"] = Relationship(
        back_populates="tracks", link_model=PlaylistTrackLink
    )


class Playlist(SQLModel, table=True):
    __tablename__ = "playlists"
    
    id: Optional[int] = Field(default=None, primary_key=True)
    name: str = Field(index=True)
    description: Optional[str] = None
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    updated_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

    tracks: List[Track] = Relationship(
        back_populates="playlists", link_model=PlaylistTrackLink
    )

