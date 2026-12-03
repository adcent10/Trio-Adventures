@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Making the INTRO narration (6 lines) + the camp opener "Chudmoor. Night." + the last 3 robot lines (2 Charis, 1 narrator) with ChatterboxTTS...
echo Load ChatterboxTTS in Ultimate TTS Studio first. About 3 minutes.
.venv\Scripts\python.exe tts_batch.py gen intro.json --refs refs --out out_intro > log_intro.txt 2>&1
type log_intro.txt
echo.
echo Done. Tell Claude in the chat.
pause
