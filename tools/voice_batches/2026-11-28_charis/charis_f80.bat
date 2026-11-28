@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Making Charis's F80 questline lines with ChatterboxTTS (46 lines: Charis, Lykor, Xylo, Skorn, Dulbers, narrator)...
echo Load ChatterboxTTS in Ultimate TTS Studio first. Window stays blank until done.
.venv\Scripts\python.exe tts_batch.py gen charis_f80.json --refs refs --out out_charis > log_charis.txt 2>&1
type log_charis.txt
echo.
echo Done. Tell Claude in the chat.
pause
