from fastapi import FastAPI, UploadFile, File, HTTPException, Depends, Form
from fastapi.staticfiles import StaticFiles
from sqlmodel import SQLModel, Session, select
from typing import List, Optional
import shutil
import uuid
import os
from pathlib import Path
from .db import get_engine, get_session
from .models import SessionModel, ImageModel
from .image_utils import process_image_and_mask, mask_to_png_bytes, png_bytes_to_mask, compute_area_mm2, compute_mean_hsv_saturation
from .settings import STORAGE_DIR, DEFAULT_PIXELS_PER_MM, APP_DIR
import io

app = FastAPI(title="MDscope вЂ” Dermoscopic Nevus Measurement API")

# mount static storage
app.mount("/static", StaticFiles(directory=str(STORAGE_DIR)), name="static")

engine = get_engine()
SQLModel.metadata.create_all(engine)

def get_db():
    with Session(engine) as session:
        yield session

@app.post("/sessions/", status_code=201)
async def create_session(
    name: str = Form("unnamed"),
    patient_name: Optional[str] = Form(None),
    patient_id: Optional[str] = Form(None),
    notes: Optional[str] = Form(None),
    pixels_per_mm: Optional[float] = Form(None),
    files: List[UploadFile] = File(...),
    db: Session = Depends(get_db)
):
    if len(files) < 1 or len(files) > 3:
        raise HTTPException(status_code=400, detail="Upload 1 to 3 images.")
    session_id = str(uuid.uuid4())
    session_folder = STORAGE_DIR / session_id
    session_folder.mkdir(parents=True, exist_ok=True)

    session = SessionModel(id=session_id, name=name, patient_name=patient_name, patient_id=patient_id, notes=notes, pixels_per_mm=pixels_per_mm)
    db.add(session)
    db.commit()

    images_data = []
    # use per-session pixels_per_mm if provided, else global default
    ppm_used = pixels_per_mm if pixels_per_mm else DEFAULT_PIXELS_PER_MM

    for idx, upload in enumerate(files):
        img_id = str(uuid.uuid4())
        extension = Path(upload.filename).suffix or ".png"
        image_path = session_folder / f"{img_id}_image{extension}"
        with image_path.open("wb") as f:
            shutil.copyfileobj(upload.file, f)

        mask, _ = process_image_and_mask(str(image_path))
        mask_bytes = mask_to_png_bytes(mask)
        mask_path = session_folder / f"{img_id}_mask.png"
        mask_path.write_bytes(mask_bytes)

        area_mm2 = compute_area_mm2(mask, ppm_used)
        mean_sat = compute_mean_hsv_saturation(str(image_path), mask)

        image_row = ImageModel(
            id=img_id,
            session_id=session_id,
            filename=image_path.name,
            image_url=f"/static/{session_id}/{image_path.name}",
            mask_url=f"/static/{session_id}/{mask_path.name}",
            area_mm2=area_mm2,
            mean_hsv_saturation=mean_sat
        )
        db.add(image_row)
        db.commit()
        images_data.append({
            "image_id": img_id,
            "image_url": image_row.image_url,
            "mask_url": image_row.mask_url,
            "area_mm2": area_mm2,
            "mean_hsv_saturation": mean_sat
        })

    return {"session_id": session_id, "name": name, "pixels_per_mm_used": ppm_used, "images": images_data}

@app.get("/sessions/{session_id}")
def get_session(session_id: str, db: Session = Depends(get_db)):
    stmt = select(SessionModel).where(SessionModel.id == session_id)
    s = db.exec(stmt).first()
    if not s:
        raise HTTPException(status_code=404, detail="Session not found")
    stmt_imgs = select(ImageModel).where(ImageModel.session_id == session_id)
    imgs = db.exec(stmt_imgs).all()
    return {
        "session_id": s.id,
        "name": s.name,
        "patient_name": s.patient_name,
        "patient_id": s.patient_id,
        "notes": s.notes,
        "pixels_per_mm": s.pixels_per_mm,
        "created_at": s.created_at,
        "images": [
            {
                "image_id": img.id,
                "image_url": img.image_url,
                "mask_url": img.mask_url,
                "area_mm2": img.area_mm2,
                "mean_hsv_saturation": img.mean_hsv_saturation
            } for img in imgs
        ]
    }

@app.get("/sessions")
def list_sessions(db: Session = Depends(get_db)):
    stmt = select(SessionModel)
    rows = db.exec(stmt).all()
    return [{"session_id": r.id, "name": r.name, "created_at": r.created_at} for r in rows]

@app.put("/sessions/{session_id}/images/{image_id}/mask")
async def update_mask(session_id: str, image_id: str, mask_file: UploadFile = File(...), db: Session = Depends(get_db)):
    stmt = select(ImageModel).where(ImageModel.id == image_id, ImageModel.session_id == session_id)
    img_row = db.exec(stmt).first()
    if not img_row:
        raise HTTPException(status_code=404, detail="Image record not found for session")

    mask_bytes = await mask_file.read()
    session_folder = STORAGE_DIR / session_id
    mask_path = session_folder / f"{image_id}_mask.png"
    mask_path.write_bytes(mask_bytes)

    image_path = session_folder / img_row.filename
    if not image_path.exists():
        raise HTTPException(status_code=500, detail="Original image not found")

    mask = png_bytes_to_mask(mask_bytes)

    # decide pixels_per_mm for this session
    stmt_s = select(SessionModel).where(SessionModel.id == session_id)
    s = db.exec(stmt_s).first()
    ppm_used = s.pixels_per_mm if (s and s.pixels_per_mm) else DEFAULT_PIXELS_PER_MM

    area_mm2 = compute_area_mm2(mask, ppm_used)
    mean_sat = compute_mean_hsv_saturation(str(image_path), mask)

    img_row.mask_url = f"/static/{session_id}/{mask_path.name}"
    img_row.area_mm2 = area_mm2
    img_row.mean_hsv_saturation = mean_sat
    db.add(img_row)
    db.commit()

    return {
        "image_id": image_id,
        "mask_url": img_row.mask_url,
        "area_mm2": area_mm2,
        "mean_hsv_saturation": mean_sat
    }
