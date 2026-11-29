@echo off
setlocal
cd /d "%~dp0"

set RUNS=30
set REPS=1000
set CORE=2
set GCCDIR=%~dp0tools\w64devkit\bin
set CLANGDIR=%~dp0tools\llvm-mingw-20261117-ucrt-x86_64\bin
set GCC=%GCCDIR%\gcc.exe
set CLANG=%CLANGDIR%\x86_64-w64-mingw32-clang.exe
set OUT=results\results_%COMPUTERNAME%.csv
set INFO=results\system_info_%COMPUTERNAME%.txt

if not exist tools mkdir tools
if not exist "%GCC%" (
    echo Extracting GCC...
    tar -xf toolchains\w64devkit.zip -C tools
)
if not exist "%CLANG%" (
    echo Extracting Clang...
    tar -xf toolchains\llvm-mingw.zip -C tools
)
if not exist "%GCC%" goto :toolerror
if not exist "%CLANG%" goto :toolerror

set PATH=%GCCDIR%;%CLANGDIR%;%PATH%

if not exist results mkdir results
if not exist bin mkdir bin
if not exist asm mkdir asm
if not exist src mkdir src
type kernel.c > src\kernel.c
type branch.c > src\branch.c
if exist "%OUT%" del "%OUT%"
if exist "results\done_%COMPUTERNAME%.txt" del "results\done_%COMPUTERNAME%.txt"

echo Compiling...
call :build gcc O0 "-O0" || goto :builderror
call :build gcc O2 "-O2" || goto :builderror
call :build gcc O3 "-O3" || goto :builderror
call :build clang O0 "-O0" || goto :builderror
call :build clang O2 "-O2" || goto :builderror
call :build clang O3 "-O3" || goto :builderror
call :build gcc O2_keepbranch "-O2 -fno-if-conversion -fno-if-conversion2 -fno-tree-vectorize" || goto :builderror

> "%INFO%" (
    echo machine: %COMPUTERNAME%
    echo date: %DATE% %TIME%
    echo runs: %RUNS%
    echo reps: %REPS%
    echo core: %CORE%
    echo.
    powershell -NoProfile -Command "Get-CimInstance Win32_Processor | Format-List Name,Manufacturer,NumberOfCores,NumberOfLogicalProcessors,MaxClockSpeed,L2CacheSize,L3CacheSize"
    powershell -NoProfile -Command "Get-CimInstance Win32_OperatingSystem | Format-List Caption,Version,BuildNumber"
    powershell -NoProfile -Command "Get-CimInstance Win32_ComputerSystem | Format-List Manufacturer,Model,TotalPhysicalMemory"
    powercfg /getactivescheme
    powershell -NoProfile -Command "Get-CimInstance Win32_Battery | Format-List BatteryStatus,EstimatedChargeRemaining"
    echo.
    "%GCC%" --version
    "%CLANG%" --version
)

echo.
echo Measuring. Do not use the computer until this window says DONE.
for %%F in (gcc_O0 gcc_O2 gcc_O3 clang_O0 clang_O2 clang_O3 gcc_O2_keepbranch) do (
    bin\branch_%%F.exe %%F "%OUT%" %RUNS% %REPS% %CORE% || goto :runerror
)

echo finished %DATE% %TIME%> "results\done_%COMPUTERNAME%.txt"
echo.
echo DONE. Results are in the "results" folder.
pause
exit /b 0

:build
if "%1"=="gcc" (set CC=%GCC%) else (set CC=%CLANG%)
"%CC%" %~3 -std=c11 -S -masm=intel src\kernel.c -o asm\kernel_%1_%2.s || exit /b 1
"%CC%" %~3 -std=c11 src\branch.c src\kernel.c -o bin\branch_%1_%2.exe || exit /b 1
exit /b 0

:toolerror
echo ERROR: compilers could not be extracted.
pause
exit /b 1

:builderror
echo ERROR: compilation failed.
pause
exit /b 1

:runerror
echo ERROR: benchmark failed.
pause
exit /b 1
