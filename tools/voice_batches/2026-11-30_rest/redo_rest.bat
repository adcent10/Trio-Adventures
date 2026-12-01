@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Redoing 4 short takes that may have extra mumbling (new seed)...
echo Load ChatterboxTTS in Ultimate TTS Studio first.
.venv\Scripts\python.exe tts_batch.py gen rest.json --refs refs --out out_rest --seed 7 --only "Aight. Now I'm locked in." --only "That's OD." --only "Oh okay." --only "MATTIAS! We need you, folk!" > log_redo_rest.txt 2>&1
type log_redo_rest.txt
echo.
echo Done. Tell Claude in the chat.
pause
