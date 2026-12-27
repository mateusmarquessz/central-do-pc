@echo off
rem Inicia a Central do PC SEM privilegios de administrador.
rem O app pede permissao (UAC) somente ao aplicar um ajuste ou instalar um driver que precise dela.
start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0CentralDoPC.ps1"
