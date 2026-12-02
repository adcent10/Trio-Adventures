@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Making the INTRO narration (6 lines) + the new camp opener "Chudmoor. Night." with ChatterboxTTS (Narrator)...
echo Load ChatterboxTTS in Ultimate TTS Studio first. About 2 minutes.
.venv\Scripts\python.exe tts_batch.py gen intro.json --refs refs --out out_intro > log_intro.txt 2>&1
type log_intro.txt
echo.
echo Done. Tell Claude in the chat.
pause
