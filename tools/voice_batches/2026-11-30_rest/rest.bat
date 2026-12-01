@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Making the LAST robot voice lines with ChatterboxTTS (142 lines: Mattias, Skorn, rats, Xylo, Lykor, Dulbers, goblins, troll)...
echo Load ChatterboxTTS in Ultimate TTS Studio first. Window stays blank until done (about 20-30 min).
.venv\Scripts\python.exe tts_batch.py gen rest.json --refs refs --out out_rest > log_rest.txt 2>&1
type log_rest.txt
echo.
echo Done. Tell Claude in the chat.
pause
