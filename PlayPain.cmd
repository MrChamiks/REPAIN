@echo off
rem Launches the recompiled PAIN. The runtime's console output goes to work\last_run.log.
rem Exit code 75 = the boot watchdog caught the stuck network-init screen: start again.
rem The log is redirected to a file, which would turn on the verbose per-event log: thousands of lines
rem a second from every thread through one file lock starve threads and break the frame pacing
rem (60 FPS interpolation). PS3_VERBOSE=1 for a debugging session.
if not defined PS3_VERBOSE set PS3_VERBOSE=0
cd /d "%~dp0work"
:run
"%~dp0port\build\PainRecomp.exe" "%~dp0game\disc\PS3_GAME\USRDIR\EBOOT.elf" > "%~dp0work\last_run.log" 2>&1
if %errorlevel%==75 goto run
