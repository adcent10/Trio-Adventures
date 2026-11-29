@echo off
cd /d "%~dp0"
call _setup.bat || exit /b 1
echo Redoing 6 Charis-questline lines with the new respellings (ah right, wuh sup, may toe see). Window stays blank until done.
.venv\Scripts\python.exe tts_batch.py gen charis_f80.json --refs refs --out out_charis --only "Oh you actually did it?? Ight. Crank hub's on the table inside. Go grab it. Don't touch NOTHING else." --only "So. Metocy. Let me tell y'all about some metocy." --only "It's not what you think. It's better. It's metocy." --only "Aight, aight. Here. Tell your boy I said wassup." --only "MY KEYS. Ight, load up. We going to Rat Hawk." --only "Ight, it's down there somewhere. I'll meet y'all at the slots." > log_charis_redo.txt 2>&1
type log_charis_redo.txt
echo.
echo Done. Tell Claude in the chat.
pause
