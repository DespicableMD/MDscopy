# build_windows.ps1
# РџСЂРёРјРµСЂРЅРё РєРѕРјР°РЅРґРё Р·Р° Р±РёР»Рґ (СЂСЉС‡РЅРѕ РёР·РїСЉР»РЅРµРЅРёРµ)
# 1) Backend (Python)
# cd backend
# python -m venv .venv
# .\.venv\Scripts\activate
# pip install -r requirements.txt pyinstaller
# pyinstaller --onefile --name mdscope main.py

# 2) Frontend (Flutter)
# cd ../frontend
# flutter pub get
# flutter build windows
# СЂРµР·СѓР»С‚Р°С‚СЉС‚ С‰Рµ Рµ РІ frontend\build\windows\runner\Release
