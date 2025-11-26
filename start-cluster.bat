@echo off
REM Windows batch script to start KV Store cluster

echo =========================================
echo   KV Store Cluster - Docker Setup
echo =========================================
echo.

REM Check if docker is installed
docker --version >nul 2>&1
if errorlevel 1 (
    echo Error: Docker is not installed
    exit /b 1
)

REM Stop any existing containers
echo Stopping existing containers...
docker-compose down

REM Build images
echo.
echo Building Docker images...
docker-compose build

REM Start services
echo.
echo Starting services...
docker-compose up -d

REM Wait for services to be ready
echo.
echo Waiting for services to be ready...
timeout /t 10 /nobreak >nul

REM Check health
echo.
echo Checking service health...
docker-compose ps

REM Test connectivity
echo.
echo Testing server connectivity...
echo.

echo Testing Server 1 (port 8081)...
curl -s http://localhost:8081/status >nul 2>&1
if %errorlevel% equ 0 (
    echo Server 1: OK
) else (
    echo Server 1: FAILED
)

echo Testing Server 2 (port 8082)...
curl -s http://localhost:8082/status >nul 2>&1
if %errorlevel% equ 0 (
    echo Server 2: OK
) else (
    echo Server 2: FAILED
)

echo Testing Server 3 (port 8083)...
curl -s http://localhost:8083/status >nul 2>&1
if %errorlevel% equ 0 (
    echo Server 3: OK
) else (
    echo Server 3: FAILED
)

echo.
echo =========================================
echo   Cluster Started Successfully!
echo =========================================
echo.
echo Services:
echo   MySQL 1:  localhost:3306
echo   MySQL 2:  localhost:3307
echo   MySQL 3:  localhost:3308
echo.
echo   Server 1: http://localhost:8081
echo   Server 2: http://localhost:8082
echo   Server 3: http://localhost:8083
echo.
echo Commands:
echo   View logs:         docker-compose logs -f
echo   View server logs:  docker-compose logs -f server1
echo   Stop cluster:      docker-compose down
echo   Restart:           docker-compose restart
echo.
echo Test commands:
echo   curl http://localhost:8081/status
echo   curl -X POST http://localhost:8081/kv/create -d "key=test&value=hello"
echo   curl http://localhost:8081/kv/read?key=test
echo.
