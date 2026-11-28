@echo off
rem Builds game\disc from your own copy of PAIN (Europe, BCES00548): run it once, before PlayPain760.cmd.
rem Without an argument a file picker opens; or pass the .iso / .zip / folder dump:  InstallPain.cmd "D:\PAIN.iso"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\install_pain.ps1" %*
