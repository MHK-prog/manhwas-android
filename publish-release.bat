@echo off
setlocal
cd /d "%~dp0"

where git >nul 2>nul
if errorlevel 1 (
  echo Git was not found. Install Git for Windows first.
  exit /b 1
)

for /f "delims=" %%B in ('git branch --show-current') do set "BRANCH=%%B"
if not "%BRANCH%"=="main" (
  echo Switch to the main branch before creating a release.
  exit /b 1
)

git fetch origin main
if errorlevel 1 exit /b 1
git merge-base --is-ancestor origin/main HEAD
if errorlevel 1 (
  echo Local main does not include origin/main. Pull or resolve Git changes, then retry.
  exit /b 1
)

set "HAS_CHANGES="
for /f "delims=" %%S in ('git status --porcelain') do set "HAS_CHANGES=1"
for /f "delims=" %%H in ('git rev-parse HEAD') do set "LOCAL_HEAD=%%H"
for /f "delims=" %%R in ('git rev-parse origin/main') do set "REMOTE_HEAD=%%R"
if not defined HAS_CHANGES if "%LOCAL_HEAD%"=="%REMOTE_HEAD%" (
  echo There are no changes or commits to publish.
  exit /b 0
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts/bump-release-version.ps1"
if errorlevel 1 exit /b 1
powershell -NoProfile -Command "$m = [regex]::Match([IO.File]::ReadAllText('app/build.gradle'), '(?m)^[ ]*versionName[ ]+''([^'']+)'''); if ($m.Success) { $m.Groups[1].Value } else { exit 1 }" > "%TEMP%\series-ticker-version.txt"
if errorlevel 1 exit /b 1
set /p "APP_VERSION="<"%TEMP%\series-ticker-version.txt"
del "%TEMP%\series-ticker-version.txt"
if not defined APP_VERSION (
  echo Could not read the new app version.
  exit /b 1
)

set /p "COMMIT_MESSAGE=Commit message (press Enter for Release v%APP_VERSION%): "
if not defined COMMIT_MESSAGE set "COMMIT_MESSAGE=Release v%APP_VERSION%"

git add -A
if errorlevel 1 exit /b 1
git commit -m "%COMMIT_MESSAGE%"
if errorlevel 1 exit /b 1
git push origin main
if errorlevel 1 exit /b 1

echo.
echo Pushed. GitHub Actions is building the signed APK and publishing Release v%APP_VERSION%.
echo Download page: https://github.com/MHK-prog/manhwas-android/releases
pause
endlocal
