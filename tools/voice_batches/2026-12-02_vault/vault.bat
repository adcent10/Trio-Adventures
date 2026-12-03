@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Making 11 lines with ChatterboxTTS: the Hills chest + the Royal Cheese Vault (narrator, Xylo, Skorn, Lykor, Vault Guardian)...
echo Load ChatterboxTTS in Ultimate TTS Studio first. About 2 minutes.
.venv\Scripts\python.exe tts_batch.py gen vault.json --refs refs --out out_vault > log_vault.txt 2>&1
type log_vault.txt
echo.
echo Done. Tell Claude in the chat.
pause
