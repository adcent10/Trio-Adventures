@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Making 18 lines with ChatterboxTTS: the INTRO narration (6) + the camp opener + the Chaos Event lines (7) + Charis (3) + 1 narrator...
echo Load ChatterboxTTS in Ultimate TTS Studio first. About 5 minutes.
.venv\Scripts\python.exe tts_batch.py gen intro.json --refs refs --out out_intro > log_intro.txt 2>&1
type log_intro.txt
echo.
echo Done. Tell Claude in the chat.
pause
