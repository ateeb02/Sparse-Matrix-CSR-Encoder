@echo off
setlocal EnableDelayedExpansion

REM ==========================================================
REM Script: run_sim.bat
REM Description: Universal ModelSim script using YAML configs per folder
REM Author: Ateeb Tahir
REM ==========================================================

REM === Set ModelSim environment ===
set MODELSIM_PATH=D:\Applications\ModelSim\modelsim_ase
set PATH=%MODELSIM_PATH%\win32aloem;%PATH%
set LM_LICENSE_FILE=%MODELSIM_PATH%\modelsim.ini

REM === Change to script directory ===
cd /d %~dp0

REM === Generate timestamp ===
for /f %%i in ('powershell -command "Get-Date -Format yyMMdd_HHmm"') do set RUN_TIME=%%i

REM === Create unique run folder under sim\runs ===
set RUN_INDEX=0
:check_run_folder
set RUN_FOLDER=sim\runs\run_%RUN_TIME%_%RUN_INDEX%
if exist "%RUN_FOLDER%" (
    set /a RUN_INDEX+=1
    goto :check_run_folder
)
mkdir "%RUN_FOLDER%"

REM === Create sim folder if it doesn't exist ===
if not exist sim (
    mkdir sim
)

REM === Clean previous work directory ===
if exist sim\work rmdir /s /q sim\work
vlib sim\work >nul

REM === Extract top module from sim.yaml ===
for /f "tokens=2 delims=:" %%a in ('findstr /b "top_module:" sim\sim.yaml') do set TOP_MODULE=%%a
for /f %%i in ('echo !TOP_MODULE! ^| powershell -Command "[Console]::In.ReadLine().Trim()"') do set TOP_MODULE=%%i

REM === Parse design.yaml and create design_files.txt ===
echo Reading design/design.yaml...
powershell -Command "Get-Content design\design.yaml | Where-Object { $_ -match '^\s*-\s' } | ForEach-Object { ($_ -replace '^\s*-\s', '').Trim() } | ForEach-Object { 'design\' + $_ } | Set-Content design_files.txt"
if not exist design_files.txt (
    echo ERROR: design_files.txt was not created.
REM    pause
    exit /b
)

REM === Parse verif.yaml and create verif_files.txt ===
echo Reading verif/verif.yaml...
powershell -Command "Get-Content verif\verif.yaml | Where-Object { $_ -match '^\s*-\s' } | ForEach-Object { ($_ -replace '^\s*-\s', '').Trim() } | ForEach-Object { 'verif\' + $_ } | Set-Content verif_files.txt"
if not exist verif_files.txt (
    echo ERROR: verif_files.txt was not created.
REM    pause
    exit /b
)

echo Contents of design_files.txt:
type design_files.txt

echo Contents of verif_files.txt:
type verif_files.txt

REM === Define log file paths ===
set BUILD_LOG=%RUN_FOLDER%\build.log
set SIM_LOG=%RUN_FOLDER%\sim_log.txt
set TRANSCRIPT_LOG=%RUN_FOLDER%\transcript

REM === Start compilation ===
echo Starting compilation...
set COMPILE_CMD=vlog -work sim\work

REM === Add design files ===
for /f %%f in (design_files.txt) do (
    set COMPILE_CMD=!COMPILE_CMD! "%%f"
)

REM === Add testbench files ===
for /f %%f in (verif_files.txt) do (
    set COMPILE_CMD=!COMPILE_CMD! "%%f"
)

REM === Run compile and log to both file and console ===
powershell -Command "cmd /c '!COMPILE_CMD!' | Tee-Object -FilePath '%BUILD_LOG%'"

if %errorlevel% neq 0 (
    echo Compilation failed.
    exit /b
) else (
    echo Compilation done.
    echo Starting simulation...
)

REM === Run simulation and log to both file and console ===
pushd sim
powershell -Command "vsim -c -lib work %TOP_MODULE% -do 'run -all; quit' | Tee-Object -FilePath '%~dp0%SIM_LOG%'"
popd

REM === Move transcript to run folder ===
if exist sim\transcript (
    move /Y sim\transcript "%TRANSCRIPT_LOG%" >nul
)

echo Logs saved in: %RUN_FOLDER%
echo Simulation done.
exit /b
