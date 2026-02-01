MDscope вЂ” Windows desktop (FastAPI backend + Flutter frontend)

РћРїРёСЃР°РЅРёРµ
- MDscope Рµ Р»РѕРєР°Р»РЅРѕ РїСЂРёР»РѕР¶РµРЅРёРµ Р·Р° РёР·РјРµСЂРІР°РЅРµ Рё СЃСЂР°РІРЅРµРЅРёРµ РЅР° РґРµСЂРјРѕСЃРєРѕРїРёС‡РЅРё РЅРµРІСѓСЃРё.
- Windows-first: desktop РєР»РёРµРЅС‚ (Flutter) + Р»РѕРєР°Р»РµРЅ Python FastAPI backend.
- РџРѕРґРґСЉСЂР¶Р° 1вЂ“3 РёР·РѕР±СЂР°Р¶РµРЅРёСЏ РЅР° СЃРµСЃРёСЏ, СЂРµРґР°РєС‚РёСЂР°РЅРµ РЅР° РјР°СЃРєР° (brush/eraser), РµРєСЃРїРѕСЂС‚РёСЂР°РЅРµ (CSV + ZIP).
- PIXELS_PER_MM РїРѕ РїРѕРґСЂР°Р·Р±РёСЂР°РЅРµ: 150.0033 (РјРѕР¶Рµ РґР° СЃРµ РїСЂРѕРјРµРЅСЏ РіР»РѕР±Р°Р»РЅРѕ Рё per-session).

Р‘СЉСЂР· СЃС‚Р°СЂС‚ (Р»РѕРєР°Р»РЅРѕ)
1) РџРѕРґРіРѕС‚РІРё Python backend:
   cd backend
   python -m venv .venv
   # Windows:
   .\.venv\Scripts\activate
   pip install -r requirements.txt
   uvicorn main:app --reload --host 127.0.0.1 --port 8000

2) РЎС‚Р°СЂС‚РёСЂР°Р№ Windows desktop РєР»РёРµРЅС‚Р° (Flutter):
   cd frontend (Р°РєРѕ РёР·РїРѕР»Р·РІР°РјРµ Flutter desktop client)
   flutter pub get
   flutter run -d windows

Git / Release
- РРЅРёС†РёР°Р»РёР·РёСЂР°Р№ git Рё push РІ https://github.com/DespicableMD/MDscopy
  (РІРёР¶ С‚СЂРёС‚Рµ git РєРѕРјР°РЅРґРё РІ РёРЅСЃС‚СЂСѓРєС†РёРёС‚Рµ)

Р•РєСЃРїРѕСЂС‚ ZIP
- РР·РїРѕР»Р·РІР°Р№ Compress-Archive (PowerShell) Р·Р° РґР° СЃСЉР·РґР°РґРµС€ MDscopy.zip (РІРёР¶ build_scripts).

Р—Р°Р±РµР»РµР¶РєРё
- Backend СЃСЉС…СЂР°РЅСЏРІР° СЃРµСЃРёРёС‚Рµ Р»РѕРєР°Р»РЅРѕ (РїРѕ РїРѕРґСЂР°Р·Р±РёСЂР°РЅРµ РІ %APPDATA%\MDscope\).
- Р—Р° Windows РёРЅСЃС‚Р°Р»Р°С‚РѕСЂ С‰Рµ РёР·РїРѕР»Р·РІР°РјРµ PyInstaller bundle + Inno Setup. РРЅСЃС‚СЂСѓРєС†РёРё С‰Рµ СЃР° РІ packaging/.
