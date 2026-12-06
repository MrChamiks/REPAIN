@echo off
rem Launches the recompiled PAIN, 07.60 title-update build (port\build760, game\EBOOT_0760.ELF).
rem Needs game\update760\USRDIR (work\update_merge.py) and the lifted levels (NOTES.md, 07.60 sections).
rem The runtime's console output goes to work\last_run760.log. Exit code 75 = the boot watchdog
rem caught the stuck network-init screen: start again.
rem The log is redirected to a file, which would turn on the verbose per-event log: thousands of lines
rem a second from every thread through one file lock starve threads and break the frame pacing
rem (60 FPS interpolation). PS3_VERBOSE=1 for a debugging session.
if not exist "%~dp0game\disc\PS3_GAME\USRDIR\EBOOT.BIN" (
  echo The game files are not installed yet: select your PAIN disc image in the window that opens.
  call "%~dp0InstallPain.cmd"
  if not exist "%~dp0game\disc\PS3_GAME\USRDIR\EBOOT.BIN" exit /b 1
)
if not exist "%~dp0port\build760\PainRecomp.exe" (
  echo The game program port\build760\PainRecomp.exe is missing: this folder has no built game.
  echo Use the folder you extracted REPAIN-760-1-programme.zip to, or build the game ^(README.md, Building^).
  echo The game program port\build760\PainRecomp.exe is missing. > "%~dp0work\last_run760.log"
  exit /b 2
)
if not defined PS3_VERBOSE set PS3_VERBOSE=0
cd /d "%~dp0work"
:run
"%~dp0port\build760\PainRecomp.exe" "%~dp0game\EBOOT_0760.ELF" > "%~dp0work\last_run760.log" 2>&1
if %errorlevel%==75 goto run
