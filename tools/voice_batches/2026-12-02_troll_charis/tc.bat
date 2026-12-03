@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Making 6 lines with ChatterboxTTS: the troll's "Aight bet", 4 Charis lines, and Xylo's "I did not see ts coming" redo (ts = T S)...
echo Load ChatterboxTTS in Ultimate TTS Studio first. About 1 minute.
.venv\Scripts\python.exe tts_batch.py gen tc.json --refs refs --out out_tc > log_tc.txt 2>&1
type log_tc.txt
echo.
echo Done. Tell Claude in the chat.
pause
