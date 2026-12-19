from fastapi import FastAPI, HTTPException, Query
from pydantic import BaseModel, Field

app = FastAPI(
    title="Tia Maps API",
    version="0.1.0",
    description="Starter API for Tia Maps. Replace demo data with an authorized source.",
)

class Site(BaseModel):
    id: int
    name_ar: str
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)
    description: str | None = None

# بيانات تجريبية فقط. لا تضع هنا مواقع أثرية حساسة أو غير مصرح بنشرها.
DEMO_SITES: list[Site] = []

@app.get("/health")
def health():
    return {"status": "ok", "service": "tia-maps-api"}

@app.get("/sites/nearby", response_model=list[Site])
def nearby_sites(
    lat: float = Query(..., ge=-90, le=90),
    lng: float = Query(..., ge=-180, le=180),
    radius_meters: int = Query(5000, gt=0, le=50000),
):
    # TODO: استبدل القائمة التجريبية باستعلام PostGIS على عمود Geography.
    # يجب أن تكون المسافة بالمتر وأن تطبق صلاحيات إظهار المواقع الحساسة.
    if not (-90 <= lat <= 90 and -180 <= lng <= 180):
        raise HTTPException(status_code=422, detail="Invalid coordinates")
    return []
