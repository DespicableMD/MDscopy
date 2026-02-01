# РќР°СЃС‚СЂРѕР№РєРё Р·Р° backend
from pathlib import Path
import os

APP_DIR = Path(os.getenv("APPDATA", Path.home() / "AppData" / "Roaming")) / "MDscope"
STORAGE_DIR = APP_DIR / "storage"
STORAGE_DIR.mkdir(parents=True, exist_ok=True)

# Р“Р»РѕР±Р°Р»РµРЅ default calibration (РјРѕР¶Рµ РґР° СЃРµ override per-session)
DEFAULT_PIXELS_PER_MM = float(os.getenv("PIXELS_PER_MM", "150.0033"))
DATABASE_URL = os.getenv("DATABASE_URL", f"sqlite:///{APP_DIR / 'database.db'}")
