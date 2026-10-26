@echo off
rem Launches the recompiled PAIN. The runtime's console output goes to work\last_run.log.
rem Exit code 75 = the boot watchdog caught the stuck network-init screen: start again.
cd /d "%~dp0work"
:run
"%~dp0port\build\PainRecomp.exe" "%~dp0game\disc\PS3_GAME\USRDIR\EBOOT.elf" > "%~dp0work\last_run.log" 2>&1
if %errorlevel%==75 goto run
