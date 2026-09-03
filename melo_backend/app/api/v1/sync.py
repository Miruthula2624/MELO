from fastapi import APIRouter, Depends, status
from sqlmodel import Session
from app.db.database import get_session
from app.schemas.sync import (
    SyncPushRequest,
    SyncPushResponse,
    SyncPullResponse,
    SyncStatusResponse,
)
from app.services.sync_service import SyncService

router = APIRouter(prefix="/api/v1/sync", tags=["sync"])


@router.post("/push", response_model=SyncPushResponse, status_code=status.HTTP_200_OK)
def push_sync(
    payload: SyncPushRequest,
    session: Session = Depends(get_session),
) -> SyncPushResponse:
    """Ingest local playlists, favorites, and playback statistics from mobile client."""
    return SyncService.process_push(session, payload)


@router.get("/pull", response_model=SyncPullResponse, status_code=status.HTTP_200_OK)
def pull_sync(
    session: Session = Depends(get_session),
) -> SyncPullResponse:
    """Retrieve server-side backup snapshots of playlists and metadata."""
    return SyncService.process_pull(session)


@router.get("/status", response_model=SyncStatusResponse, status_code=status.HTTP_200_OK)
def sync_status(
    session: Session = Depends(get_session),
) -> SyncStatusResponse:
    """Check sync service health and catalog totals."""
    return SyncService.get_status(session)
