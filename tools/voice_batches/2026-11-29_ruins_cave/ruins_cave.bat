@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Making the Old Ruins + Rat Cave lines with ChatterboxTTS (109 lines: Xylo, Skorn, Lykor, the rats, Charis)...
echo Load ChatterboxTTS in Ultimate TTS Studio first. Window stays blank until done.
.venv\Scripts\python.exe tts_batch.py gen ruins_cave.json --refs refs --out out_ruins_cave > log_ruins_cave.txt 2>&1
type log_ruins_cave.txt
echo.
echo Done. Tell Claude in the chat.
pause
