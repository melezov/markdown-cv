@echo off
setlocal

set CV_FONT=Poppins

rem This is an optimisation to where the font can be found inside the "/fonts" folder
rem Otherwise, pandoc will spend bloody ages looking through gigabytes of fonts
rem (it will work if this is left to empty, but it speeds up the conversion immensly)
set CV_FONT_PATH_IN_GOOGLE_FONTS=/poppins

set PANDOC=pandoc/extra:3.9.0.2-alpine
set FONTS=fonts
set WORKSPACE=tmp

set DEBUG=true
set OPEN=true

pushd "%~dp0"

rem Check prerequisites - are there any MD files?
set MD_COUNT=0
for %%F in (*.md) do if /i not "%%F"=="README.md" set /a MD_COUNT+=1
if %MD_COUNT%==0 set "FAIL_MSG=No .md files found in %~dp0, exiting." & goto :fail

rem Check prerequisites - is Docker available?
docker info >nul 2>&1
if errorlevel 1 set "FAIL_MSG=Docker is not available - it may not be installed or the daemon is not running, exiting." & goto :fail

rem Cleanup working folder
if exist "%WORKSPACE%" rmdir /s /q "%WORKSPACE%"
mkdir "%WORKSPACE%"
for %%F in (*.md) do (
    if /i not "%%F"=="README.md" copy /Y "%%F" "%WORKSPACE%\" >nul 2>&1
)
if errorlevel 1 set "FAIL_MSG=Could not stage .md files into %WORKSPACE%, exiting." & goto :fail

rem Ensure Pandoc Docker image exists
docker image inspect %PANDOC% >nul 2>&1
if errorlevel 1 (
    echo.
    echo Downloading PANDOC image, this may take a while ...
    echo.
    docker pull %PANDOC%
    if errorlevel 1 set "FAIL_MSG=Unable to pull Pandoc image, exiting." & goto :fail
)

rem Ensure Google Fonts are downloaded
if not exist "%FONTS%" (
    echo.
    echo Downloading Google Fonts [one-time effort, ~1.6Gb], this may take a while ...
    echo.
    rem Google does not support downloading a single font family via cli, so we'll get the whole repo from GitHub
    rem This is also useful for quickly testing out different fonts through Pandoc
    curl -L https://github.com/google/fonts/archive/main.tar.gz ^
        | tar x -C "%WORKSPACE%" --strip-components=1 "fonts-main/ofl"
    if errorlevel 1 set "FAIL_MSG=Could not retrieve Google Fonts, exiting." & goto :fail

    rem Atomically create the fonts cache folder to prevent confusion due to partial downloads
    move "%WORKSPACE%\ofl" "%FONTS%"
)

rem We have everything we need locally - from now on, we can work offline

for %%F in ("%WORKSPACE%\*.md") do (
    call :convert "%%~nxF"
    if errorlevel 1 set "FAIL_MSG=Error converting %%~nxF, exiting." & goto :fail
)

goto :end

rem -----------------------------------------------------------------------

:fail
echo %FAIL_MSG%
:end
if NOT "%DEBUG%"=="true" (
    rem Cleanup output logs and intermediary files if we're not debugging
    if exist "%WORKSPACE%" rmdir /s /q "%WORKSPACE%"
)
popd
if defined FAIL_MSG exit /b 1
exit /b 0

rem -----------------------------------------------------------------------

:convert
set CV_MD=%~1
set CV_PDF=%~n1.pdf

echo.
echo Converting %CV_MD% to PDF ...
echo.

if exist "%CV_PDF%" del "%CV_PDF%"
if exist "%CV_PDF%" (
    echo Could not remove existing PDF: "%~dp0%CV_PDF%", exiting.
    exit /b 1
)

rem There are some cosmetic tweaks in this Pandoc invocation regarding colors, headers, spacing, fonts and other non-semantic parameters
rem These could have been placed in the CV Markdown file, but the goal was to separate presentation from the actual content,
rem assuming that all CVs will use the same styling.
docker run --rm ^
    -v "%~dp0%WORKSPACE%:/data" ^
    -v "%~dp0%FONTS%%CV_FONT_PATH_IN_GOOGLE_FONTS%:/usr/share/fonts/truetype/custom:ro" ^
    %PANDOC% ^
    "%CV_MD%" ^
    -o "%CV_PDF%" ^
    --pdf-engine=xelatex ^
    --template=eisvogel ^
    -V "disable-header-and-footer:true" ^
    -V "pagestyle:empty" ^
    -V "linkcolor:blue" ^
    -V "mainfont:%CV_FONT%" ^
    -V "geometry:left=1.5cm,right=1.5cm,top=2cm,bottom=2cm" ^
    -V "header-includes=\hyphenpenalty=10000\relax\exhyphenpenalty=10000\relax" ^
    --verbose >"%WORKSPACE%\%~n1.pandoc.log" 2>&1
if errorlevel 1 (
    echo Pandoc exited with error level: %ERRORLEVEL% >>"%WORKSPACE%\%~n1.pandoc.log"
    if "%DEBUG%"=="true" type "%WORKSPACE%\%~n1.pandoc.log" && echo.
    echo Error while running CV to PDF conversion
    exit /b 1
)

move "%WORKSPACE%\%CV_PDF%" . >nul 2>&1
if errorlevel 1 (
    echo Could not move PDF out of the workspace: "%~dp0%WORKSPACE%\%CV_PDF%"
    exit /b 1
)
echo Created: "%~dp0%CV_PDF%"

if "%OPEN%"=="true" (
    echo Opening PDF ...
    rem This should fire up whatever the default PDF viewer is associated with .pdf files
    start "" /D "%~dp0." "%CV_PDF%"
)

exit /b 0
