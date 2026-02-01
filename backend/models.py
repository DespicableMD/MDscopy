from sqlmodel import SQLModel, Field
from datetime import datetime
from typing import Optional
import uuid

class SessionModel(SQLModel, table=True):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()), primary_key=True)
    name: str = Field(default="unnamed")
    patient_name: Optional[str] = None
    patient_id: Optional[str] = None
    notes: Optional[str] = None
    pixels_per_mm: Optional[float] = None  # per-session override (if None, use global)
    created_at: datetime = Field(default_factory=datetime.utcnow)

class ImageModel(SQLModel, table=True):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()), primary_key=True)
    session_id: str = Field(index=True)
    filename: str
    image_url: str
    mask_url: str
    area_mm2: Optional[float] = None
    mean_hsv_saturation: Optional[float] = None
