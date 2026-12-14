@echo off
rem AirPi Receiver - installer for Windows 10/11 (uses the built-in OpenSSH client).
rem It connects to the Raspberry Pi and starts the step-by-step installer there (language, components, ...).
rem Your password is typed directly into SSH and sudo - this file never sees or stores it.
chcp 65001 >nul
title AirPi Receiver
cls
echo.
echo    AirPi Receiver  -  AirPlay 2 / Spotify Connect / Bluetooth for any speaker
echo    =========================================================================
echo.
echo    You need a Raspberry Pi 3 or 4 with Raspberry Pi OS Lite (64-bit), connected to
echo    your network, with SSH enabled (Raspberry Pi Imager - Services - Enable SSH).
echo    Nothing is installed on this computer.
echo.
echo    AirPi Receiver is free software provided "AS IS", without warranty of any kind.
echo    Use an SD card without important data.
echo.
where ssh >nul 2>nul || (
  echo    The SSH client is missing. Windows Settings - System - Optional features - add "OpenSSH Client".
  pause & exit /b 1
)
set "HOST=airpi.local"
set /p "HOST=   IP address or name of the Raspberry Pi [airpi.local]: "
set "PIUSER=pi"
set /p "PIUSER=   Username on the Raspberry Pi [pi]: "
echo.
echo    Connecting... type the Raspberry Pi password when asked (twice: SSH and sudo).
echo    The password is not shown while typing - that is normal.
echo.
ssh -t -o StrictHostKeyChecking=accept-new "%PIUSER%@%HOST%" "T=$(mktemp -d) && curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/install.sh -o $T/install.sh && sudo bash $T/install.sh"
echo.
if errorlevel 1 (
  echo    Something went wrong - see the messages above. You can simply run this file again.
) else (
  echo    Done. Open  http://%HOST%/  in your browser.
  echo    If you like AirPi Receiver, you can buy me a coffee: https://buymeacoffee.com/alanes
)
echo.
pause
