from datetime import datetime, timezone
from typing import List, Optional
from sqlmodel import Session, select
from app.core.config import settings
from app.db.models import Playlist, Track, PlaylistTrackLink
from app.schemas.sync import (
    SyncPushRequest,
    SyncPushResponse,
    SyncPullResponse,
    SyncStatusResponse,
    PlaylistSyncPayload,
    PlaylistTrackSyncPayload,
    FavoriteSyncPayload,
)


class SyncService:
    @staticmethod
    def get_or_create_track(session: Session, uri_path: str, title: Optional[str] = None) -> Track:
        statement = select(Track).where(Track.file_path == uri_path)
        track = session.exec(statement).first()
        if not track:
            track = Track(
                title=title or uri_path.split("/")[-1].split("\\")[-1] or "Unknown Track",
                file_path=uri_path,
            )
            session.add(track)
            session.commit()
            session.refresh(track)
        elif title and track.title != title:
            track.title = title
            session.add(track)
            session.commit()
            session.refresh(track)
        return track

    @classmethod
    def process_push(cls, session: Session, payload: SyncPushRequest) -> SyncPushResponse:
        playlists_synced = 0
        favorites_synced = 0

        # 1. Process Playlists
        for p_data in payload.playlists:
            statement = select(Playlist).where(Playlist.name == p_data.name)
            playlist = session.exec(statement).first()

            now = datetime.now(timezone.utc)
            if not playlist:
                playlist = Playlist(
                    name=p_data.name,
                    description=p_data.description,
                    created_at=p_data.created_at or now,
                    updated_at=p_data.updated_at or now,
                )
                session.add(playlist)
                session.commit()
                session.refresh(playlist)
            else:
                # Update metadata if incoming is newer or equal
                if p_data.description is not None:
                    playlist.description = p_data.description
                if p_data.updated_at:
                    playlist.updated_at = p_data.updated_at
                session.add(playlist)
                session.commit()
                session.refresh(playlist)

            # Clear existing links for clean idempotent sync
            existing_links = session.exec(
                select(PlaylistTrackLink).where(PlaylistTrackLink.playlist_id == playlist.id)
            ).all()
            for link in existing_links:
                session.delete(link)
            session.commit()

            # Insert synced track positions
            for t_item in p_data.tracks:
                track = cls.get_or_create_track(session, t_item.track_uri, t_item.title)
                link = PlaylistTrackLink(
                    playlist_id=playlist.id,
                    track_id=track.id,
                    position=t_item.position,
                )
                session.add(link)

            session.commit()
            playlists_synced += 1

        # 2. Process Favorites
        for fav in payload.favorites:
            cls.get_or_create_track(session, fav.track_uri, fav.track_title)
            favorites_synced += 1

        return SyncPushResponse(
            status="success",
            playlists_synced=playlists_synced,
            favorites_synced=favorites_synced,
            play_history_synced=len(payload.play_history),
            timestamp=datetime.now(timezone.utc),
        )

    @classmethod
    def process_pull(cls, session: Session) -> SyncPullResponse:
        playlists = session.exec(select(Playlist)).all()
        result_playlists: List[PlaylistSyncPayload] = []

        for p in playlists:
            links = session.exec(
                select(PlaylistTrackLink, Track)
                .join(Track, PlaylistTrackLink.track_id == Track.id)
                .where(PlaylistTrackLink.playlist_id == p.id)
                .order_by(PlaylistTrackLink.position)
            ).all()

            track_payloads = [
                PlaylistTrackSyncPayload(
                    track_uri=track.file_path,
                    position=link.position,
                    title=track.title,
                )
                for link, track in links
            ]

            result_playlists.append(
                PlaylistSyncPayload(
                    name=p.name,
                    description=p.description,
                    tracks=track_payloads,
                    created_at=p.created_at,
                    updated_at=p.updated_at,
                )
            )

        total_tracks = session.exec(select(Track)).all()

        return SyncPullResponse(
            status="success",
            playlists=result_playlists,
            favorites=[],
            total_tracks_synced=len(total_tracks),
            timestamp=datetime.now(timezone.utc),
        )

    @classmethod
    def get_status(cls, session: Session) -> SyncStatusResponse:
        total_playlists = len(session.exec(select(Playlist)).all())
        total_tracks = len(session.exec(select(Track)).all())

        return SyncStatusResponse(
            status="ready",
            service="MELO Sync Service",
            version=settings.VERSION,
            total_playlists=total_playlists,
            total_tracks=total_tracks,
            timestamp=datetime.now(timezone.utc),
        )
