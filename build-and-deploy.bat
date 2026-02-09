@echo off
setlocal enabledelayedexpansion

:: ========================================
:: Carregar build.properties
:: ========================================
for /f "tokens=1,2 delims==" %%a in (build.properties) do (
    set "%%a=%%b"
)

:: ========================================
:: Resolver ROOT_PATH
:: ========================================
pushd "%~dp0%ROOT_PATH%" >nul
set "ROOT_PATH=%cd%"
popd >nul

:: Caminhos absolutos
set "FRONTEND_PATH=%ROOT_PATH%\%FRONTEND_DIR%"
set "NGINX_PATH=%ROOT_PATH%\%NGINX_DIR%"
set "CONTAINER_NAME=repository-frontend"
set "DEST_PATH=%NGINX_PATH%\frontend\dist\repository-frontend"

echo ========================================
echo [INFO] Build do Frontend
echo FRONTEND_PATH = %FRONTEND_PATH%
echo NGINX_PATH    = %NGINX_PATH%
echo CONTAINER     = %CONTAINER_NAME%
echo ========================================

:: ========================================
:: Build do React
:: ========================================
cd /d "%FRONTEND_PATH%" || goto :error

echo [INFO] Instalando dependencias...
call npm install
if errorlevel 1 goto :error

echo [INFO] Gerando build...
call npm run build
if errorlevel 1 goto :error

:: ========================================
:: Validar build
:: ========================================
if not exist "%FRONTEND_PATH%\dist" (
    echo [ERRO] Pasta dist nao encontrada
    goto :error
)

:: ========================================
:: Limpar pasta de destino
:: ========================================
echo [INFO] Limpando pasta destino...
if exist "%DEST_PATH%" (
    rmdir /s /q "%DEST_PATH%"
    if errorlevel 1 goto :error
)

mkdir "%DEST_PATH%"
if errorlevel 1 goto :error

:: ========================================
:: Copiar build para o NGINX
:: ========================================
echo [INFO] Copiando arquivos para o NGINX...
xcopy /s /e /y "%FRONTEND_PATH%\dist\*" "%DEST_PATH%\"
if errorlevel 1 goto :error

:: ========================================
:: Docker
:: ========================================
echo [INFO] Removendo container antigo (se existir)...
docker rm -f %CONTAINER_NAME% >nul 2>&1

echo [INFO] Subindo container NGINX...
docker run --name %CONTAINER_NAME% ^
-v "%NGINX_PATH%\frontend\dist:/usr/share/nginx/html" ^
-v "%NGINX_PATH%\nginx.conf:/etc/nginx/nginx.conf" ^
-p 8080:8080 -d nginx
if errorlevel 1 goto :error

:: ========================================
:: Finalizacao
:: ========================================
echo ========================================
echo [SUCESSO] Build e deploy finalizado
echo ========================================
pause
exit /b 0

:: ========================================
:: Tratamento de erro
:: ========================================
:error
echo ========================================
echo [ERRO] O processo falhou. Verifique as mensagens acima.
echo ========================================
pause
exit /b 1
