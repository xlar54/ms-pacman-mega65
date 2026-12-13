@echo off
setlocal
REM Adapted from the MEGA65 template's build.bat for this game's assets.
cd /d "%~dp0"
set "PROJECT=ms-pacman"
if not exist target mkdir target
REM Keep c1541 settings within the build directory.
if not exist target\userprofile\AppData\Roaming\vice mkdir target\userprofile\AppData\Roaming\vice
set "USERPROFILE=%CD%\target\userprofile"
set "APPDATA=%USERPROFILE%\AppData\Roaming"

python tools\build_assets.py
if errorlevel 1 exit /b 1
python tools\check_colours.py
if errorlevel 1 exit /b 1
.\64tass.exe -C -I src --line-numbers %M65DEFS% src\main.asm --cbm-prg -l target\%PROJECT%.lbl -L target\%PROJECT%.lst -o target\%PROJECT%
if errorlevel 1 exit /b 1
python tools\autoboot.py %PROJECT% target\autoboot
if errorlevel 1 exit /b 1

pushd target
..\c1541.exe -format "%PROJECT%,01" d81 %PROJECT%.d81 -attach %PROJECT%.d81 -write autoboot autoboot.c65 -write %PROJECT% %PROJECT% -write assets/acts acts -list
if errorlevel 1 (popd & exit /b 1)
popd
echo Built target\%PROJECT%.d81
