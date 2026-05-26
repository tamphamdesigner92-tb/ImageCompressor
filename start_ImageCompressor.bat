@echo off
setlocal enabledelayedexpansion

REM ================================================================
REM IMAGE COMPRESSOR STARTUP SCRIPT FOR WINDOWS
REM ================================================================

set "START_PORT=5000"
set "MAX_PORT_ATTEMPTS=10"
set "PORT="

cd /d "%~dp0"

echo ================== Khoi dong ung dung Nen Anh ==================

if not exist "app.py" (
    echo LOI: Khong tim thay file app.py trong thu muc hien tai.
    pause
    exit /b 1
)

echo [SETUP] Dang tim port trong...
set /a LAST_OFFSET=%MAX_PORT_ATTEMPTS%-1
for /L %%i in (0,1,%LAST_OFFSET%) do (
    set /a CANDIDATE=%START_PORT%+%%i
    netstat -ano | findstr /R /C:":!CANDIDATE! .*LISTENING" >nul
    if errorlevel 1 (
        set "PORT=!CANDIDATE!"
        goto :port_found
    )
)

:port_not_found
set /a END_PORT=%START_PORT%+%MAX_PORT_ATTEMPTS%-1
echo LOI: Khong tim thay port trong tu %START_PORT% den %END_PORT%.
pause
exit /b 1

:port_found
echo [OK] Port duoc chon: %PORT%

if not exist "venv" (
    echo [SETUP] Tao moi truong ao venv...
    py -3 -m venv venv 2>nul
    if errorlevel 1 (
        python -m venv venv
        if errorlevel 1 (
            echo LOI: Khong tao duoc venv. Hay cai dat Python 3.
            pause
            exit /b 1
        )
    )
) else (
    echo [SETUP] Da tim thay venv.
)

set "PYTHON_EXEC=venv\Scripts\python.exe"
if not exist "%PYTHON_EXEC%" (
    echo LOI: Khong tim thay %PYTHON_EXEC%.
    pause
    exit /b 1
)

echo [SETUP] Kiem tra va cai thu vien...
"%PYTHON_EXEC%" -m pip show Flask >nul 2>&1
if errorlevel 1 (
    "%PYTHON_EXEC%" -m pip install Flask Pillow
    if errorlevel 1 (
        echo LOI: Khong cai dat duoc dependencies.
        pause
        exit /b 1
    )
)

echo [START] Mo trinh duyet va chay server tai http://localhost:%PORT%
start "" "http://localhost:%PORT%"

set "FLASK_PORT=%PORT%"
"%PYTHON_EXEC%" app.py

endlocal
