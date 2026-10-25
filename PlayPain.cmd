@echo off
rem Launches the recompiled PAIN. The runtime's console output goes to work\last_run.log.
cd /d "%~dp0work"
"%~dp0port\build\PainRecomp.exe" "%~dp0game\disc\PS3_GAME\USRDIR\EBOOT.elf" > "%~dp0work\last_run.log" 2>&1
