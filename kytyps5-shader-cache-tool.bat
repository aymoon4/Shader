@echo off
setlocal EnableExtensions
title KytyPS5 - find and copy precompiled shader caches

set "TMPLIST=%TEMP%\kytyps5_cache_search.txt"
set "CACHE="
set "SRC="
set "SUB="
set "TARGET="

echo.
echo  ====================================================================
echo    KytyPS5 - find and copy precompiled shader caches
echo  ====================================================================
echo.
echo  The precompile step stores its results in a folder called
echo  _PipelineCache, in the subfolder "static". This tool finds that
echo  folder and lets you copy it somewhere else.
echo.

rem ---- 1) look next to this .bat, then in the current folder ----
if exist "%~dp0_PipelineCache\" set "CACHE=%~dp0_PipelineCache"
if not defined CACHE if exist "%CD%\_PipelineCache\" set "CACHE=%CD%\_PipelineCache"
if defined CACHE goto :found

rem ---- 2) search for it ----
:ask_root
echo  I could not find _PipelineCache next to this file.
echo.
echo    - Drag your KytyPS5 folder into this window and press Enter, or
echo    - type a folder to search, or
echo    - press Enter on its own to search your user profile, or
echo    - type ALL to search every drive (can be slow).
echo.
set "ROOT="
set /p "ROOT=  Folder: "
if defined ROOT set "ROOT=%ROOT:"=%"
if not defined ROOT set "ROOT=%USERPROFILE%"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
if exist "%TMPLIST%" del "%TMPLIST%" >nul 2>&1
echo.

if /i "%ROOT%"=="ALL" goto :search_all
if exist "%ROOT%\" goto :root_ok
echo  That folder does not exist: "%ROOT%"
echo.
goto :ask_root

:root_ok
call :search "%ROOT%"
goto :search_done

:search_all
for %%L in (C D E F G H I J K L M N O P Q R S T U V W X Y Z) do if exist "%%L:\" call :search "%%L:"

:search_done
if not exist "%TMPLIST%" goto :notfound

set "COUNT=0"
for /f %%N in ('find /c /v "" ^< "%TMPLIST%"') do set "COUNT=%%N"
if "%COUNT%"=="1" goto :one

echo.
echo  Found %COUNT% folders:
echo.
findstr /n "^" "%TMPLIST%"
echo.

:pick
set "PICK="
set /p "PICK=  Use which one (1-%COUNT%): "
set "PICKN=0"
if defined PICK set /a PICKN=PICK 2>nul
if %PICKN% lss 1 goto :pick
if %PICKN% gtr %COUNT% goto :pick
set /a SKIPN=PICKN-1
for /f "usebackq skip=%SKIPN% delims=" %%D in ("%TMPLIST%") do set "CACHE=%%D" & goto :found

:one
set /p CACHE=<"%TMPLIST%"

rem ---- 3) show what is inside ----
:found
echo.
echo  --------------------------------------------------------------------
echo   Found: "%CACHE%"
echo  --------------------------------------------------------------------
echo.
echo  Folders inside it:
dir "%CACHE%" /ad /b
echo.

if exist "%CACHE%\static\" goto :has_static
echo  [No "static" folder here - the precompile step has not produced one yet]
goto :after_static
:has_static
echo  Precompiled shaders (static), biggest first:
echo.
dir "%CACHE%\static" /a-d /o-s
:after_static

if not exist "%CACHE%\warmup-v2\" goto :menu
echo.
echo  Warm-up recordings (warmup-v2):
echo.
dir "%CACHE%\warmup-v2" /s /a-d /o-s

rem ---- 4) what to copy ----
:menu
echo.
echo  What do you want to copy?
echo.
echo    [1] Precompiled shaders only   - _PipelineCache\static
echo    [2] The whole _PipelineCache   - static + warm-up recordings + the rest
echo    [Q] Quit
echo.
set "CHOICE="
set /p "CHOICE=  Choice: "
if /i "%CHOICE%"=="Q" goto :end
if "%CHOICE%"=="2" goto :choose_all
if not "%CHOICE%"=="1" goto :menu
if exist "%CACHE%\static\" goto :choose_static
echo.
echo  There is no "static" folder here, so option 1 has nothing to copy.
goto :menu

:choose_static
set "SRC=%CACHE%\static"
set "SUB=\static"
goto :ask_dest

:choose_all
set "SRC=%CACHE%"
set "SUB="

rem ---- 5) where to copy it ----
:ask_dest
echo.
echo  Where should the copy go?
echo  Drag the destination folder into this window, or type its path.
echo  It is created if it does not exist. Type Q to quit.
echo.
set "DEST="
set /p "DEST=  Destination: "
if not defined DEST goto :ask_dest
set "DEST=%DEST:"=%"
if not defined DEST goto :ask_dest
if /i "%DEST%"=="Q" goto :end
if "%DEST:~-1%"=="\" set "DEST=%DEST:~0,-1%"
if not defined DEST goto :ask_dest

set "TARGET=%DEST%\_PipelineCache%SUB%"

rem never copy a folder into itself
if /i "%TARGET%"=="%SRC%" goto :same_place
call set "TMPX=%%TARGET:%SRC%\=%%"
if /i not "%TMPX%"=="%TARGET%" goto :same_place

echo.
echo  About to copy
echo    from: "%SRC%"
echo    to:   "%TARGET%"
echo.
echo  Files that already exist there are only replaced when they differ,
echo  so running this again later just updates your copy.
echo.
choice /c YN /n /m "  Start copying? [Y/N] "
if errorlevel 2 goto :ask_dest

if not exist "%TARGET%\" mkdir "%TARGET%" 2>nul
if not exist "%TARGET%\" goto :mkfail

echo.
robocopy "%SRC%" "%TARGET%" /E /R:1 /W:1 /NP
set "RC=%ERRORLEVEL%"
if %RC% geq 8 goto :copyfail

echo.
echo  Done. Copied to "%TARGET%"
echo.
choice /c YN /n /m "  Open that folder in Explorer? [Y/N] "
if errorlevel 2 goto :end
explorer "%TARGET%"
goto :end

:same_place
echo.
echo  The destination cannot be the source folder or a folder inside it.
goto :ask_dest

:mkfail
echo.
echo  Could not create "%TARGET%". Check the path and your permissions.
goto :ask_dest

:copyfail
echo.
echo  robocopy reported a problem (exit code %RC%). The copy may be incomplete.
echo  Check the free space on the destination drive and try again.
goto :end

:notfound
echo.
echo  No _PipelineCache folder was found.
echo  It only exists once the precompile step has run. If KytyPS5 is
echo  installed somewhere else, point me at that folder, or type ALL.
echo.
choice /c YN /n /m "  Search again? [Y/N] "
if errorlevel 2 goto :end
goto :ask_root

:end
if exist "%TMPLIST%" del "%TMPLIST%" >nul 2>&1
echo.
pause
endlocal
exit /b 0

rem ---- subroutine: collect every _PipelineCache folder below %~1 ----
:search
echo  Searching "%~1" ...
for /f "delims=" %%D in ('dir /s /b /ad "%~1\_PipelineCache" 2^>nul') do >>"%TMPLIST%" echo(%%D
exit /b 0
