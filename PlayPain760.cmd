@echo off
rem Launches the recompiled PAIN, 07.60 title-update build (port\build760, game\EBOOT_0760.ELF).
rem Needs game\update760\USRDIR (work\update_merge.py) and the lifted levels (NOTES.md, 07.60 sections).
rem The runtime's console output goes to work\last_run760.log. Exit code 75 = the boot watchdog
rem caught the stuck network-init screen: start again.
cd /d "%~dp0work"
:run
"%~dp0port\build760\PainRecomp.exe" "%~dp0game\EBOOT_0760.ELF" > "%~dp0work\last_run760.log" 2>&1
if %errorlevel%==75 goto run
