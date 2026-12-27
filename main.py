"""TIA Maps API.

When DATABASE_URL is configured, public nearby-site queries use PostGIS.
The standalone demo never presents synthetic features as verified evidence.
"""
from __future__ import annotations

import hashlib
import json
import os
from datetime import datetime, timezone
from typing import Any

from fastapi import FastAPI, Header, HTTPException, Query
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine
from sqlalchemy.exc import SQLAlchemyError

app = FastAPI(
    title="TIA Maps API",
    version="1.0.0",
    description=(
        "Offline-first field mapping API. Synthetic demo records are explicitly "
        "marked and are not archaeological, geological, or thermal observations."
    ),
)

DATABASE_URL = os.getenv("DATABASE_URL", "")
engine: Engine | None = create_engine(DATABASE_URL, pool_pre_ping=True) if DATABASE_URL else None
DEMO_ENABLED = os.getenv("TIA_ENABLE_SYNTHETIC_DEMO", "true").lower() == "true"


class Site(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: str
    name_ar: str
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)
    description: str
    source_type: str
    is_mock: bool
    uncertainty_bounds: dict[str, float] | None = None
    sensor_fusion_mode: str | None = None
    raw_sha256: str | None = None
    record_sha256: str | None = None


def _digest(data: dict[str, Any]) -> str:
    canonical = json.dumps(data, sort_keys=True, ensure_ascii=False, separators=(",", ":"))
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


def _demo_site() -> Site:
    # Deliberately generic synthetic coordinates; not a surveyed location.
    record: dict[str, Any] = {
        "id": "MOCK-DEMO-001",
        "name_ar": "نقطة تدريب افتراضية",
        "latitude": 32.2500,
        "longitude": 37.2500,
        "description": "سجل اصطناعي لا يمثل موقعاً أثرياً أو قراءة ميدانية.",
        "source_type": "MOCK_DEMO",
        "is_mock": True,
        "uncertainty_bounds": {"horizontal_m": 25000.0},
        "sensor_fusion_mode": "none",
    }
    record["raw_sha256"] = _digest({"id": record["id"], "coordinates": "synthetic"})
    record["record_sha256"] = _digest(record)
    return Site(**record)


@app.get("/health")
def health() -> dict[str, str]:
    return {
        "status": "ok",
        "service": "tia-maps-api",
        "database": "postgis" if engine else "not_configured",
    }


@app.get("/sites/nearby", response_model=list[Site])
def nearby_sites(
    lat: float = Query(..., ge=-90, le=90),
    lng: float = Query(..., ge=-180, le=180),
    radius_meters: int = Query(5000, gt=0, le=50000),
    x_tia_role: str = Header(default="public"),
) -> list[Site]:
    """Return only public records; restricted features are never returned here."""
    if engine is not None:
        try:
            with engine.connect() as connection:
                rows = connection.execute(
                    text(
                        """
                        SELECT id, name_ar, ST_Y(public_geom) AS latitude,
                               ST_X(public_geom) AS longitude, description,
                               source_type, is_mock, uncertainty_bounds,
                               sensor_fusion_mode, raw_sha256, record_sha256
                        FROM sites
                        WHERE visibility = 'public'
                          AND ST_DWithin(
                              public_geom::geography,
                              ST_SetSRID(ST_MakePoint(:lng, :lat), 4326)::geography,
                              :radius
                          )
                        ORDER BY public_geom <-> ST_SetSRID(ST_MakePoint(:lng, :lat), 4326)
                        LIMIT 500
                        """
                    ),
                    {"lat": lat, "lng": lng, "radius": radius_meters},
                ).mappings()
                return [Site(**dict(row)) for row in rows]
        except SQLAlchemyError as exc:
            raise HTTPException(status_code=503, detail="PostGIS query failed") from exc

    # An explicit demo response is preferable to an empty, success-shaped fallback.
    if DEMO_ENABLED and x_tia_role == "demo":
        return [_demo_site()]
    return []


@app.get("/meta/transparency")
def transparency() -> dict[str, Any]:
    return {
        "demo_enabled": DEMO_ENABLED,
        "demo_source_type": "MOCK_DEMO",
        "default_visibility": "public",
        "sensitive_coordinates": "not exposed by the public nearby endpoint",
        "updated_at": datetime.now(timezone.utc).isoformat(),
    }
