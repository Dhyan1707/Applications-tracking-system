# ==============================================================================
# JCPL TalentHub — Combined Frontend & Backend Development Runner (Windows)
# Starts FastAPI (port 8000) and Next.js (port 3000) together.
# ==============================================================================

$ErrorActionPreference = "Stop"
$RootDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Set-Location $RootDir

if (-not (Test-Path ".env")) {
    Write-Host "[INFO] Creating .env from .env.example (update Supabase keys before signing in)..." -ForegroundColor Yellow
    Copy-Item ".env.example" ".env"
}

# Sync only NEXT_PUBLIC_* variables to frontend/.env.local (never server secrets)
$PublicVars = Get-Content ".env" | Where-Object { $_ -match '^NEXT_PUBLIC_' }
Set-Content -Path (Join-Path $RootDir "frontend\.env.local") -Value $PublicVars -Encoding UTF8

$BackendDir = Join-Path $RootDir "backend"
$FrontendDir = Join-Path $RootDir "frontend"
$VenvPython = Join-Path $BackendDir ".venv\Scripts\python.exe"

$PythonExe = (Get-Command python -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike "*WindowsApps*" } | Select-Object -First 1 -ExpandProperty Source)
if (-not $PythonExe) {
    $PythonExe = "C:\Users\dell\AppData\Local\Programs\Python\Python312\python.exe"
}
$NpmCmd = (Get-Command npm.cmd -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source)
if (-not $NpmCmd) {
    $NpmCmd = "C:\Program Files\nodejs\npm.cmd"
}
$NodeDir = Split-Path -Parent $NpmCmd
if ($env:PATH -notlike "*$NodeDir*") {
    $env:PATH = "$NodeDir;$env:PATH"
}

if (-not (Test-Path $VenvPython)) {
    Write-Host "[INFO] Creating Python virtual environment in backend\.venv..." -ForegroundColor Cyan
    & $PythonExe -m venv (Join-Path $BackendDir ".venv")
    & $VenvPython -m pip install --upgrade pip
    & $VenvPython -m pip install -r (Join-Path $BackendDir "requirements.txt")
}

if (-not (Test-Path (Join-Path $FrontendDir "node_modules"))) {
    Write-Host "[INFO] Installing frontend npm dependencies..." -ForegroundColor Cyan
    Push-Location $FrontendDir
    & $NpmCmd install
    Pop-Location
}

Write-Host "[INFO] Starting FastAPI Backend on http://localhost:8000 ..." -ForegroundColor Green
$BackendProc = Start-Process -FilePath $VenvPython `
    -ArgumentList "-m", "uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--reload" `
    -WorkingDirectory $BackendDir `
    -PassThru -NoNewWindow

Write-Host "[INFO] Starting Next.js Frontend on http://localhost:3000 ..." -ForegroundColor Green
$FrontendProc = Start-Process -FilePath $NpmCmd `
    -ArgumentList "run", "dev" `
    -WorkingDirectory $FrontendDir `
    -PassThru -NoNewWindow

Write-Host ""
Write-Host "JCPL TalentHub running:" -ForegroundColor Cyan
Write-Host "  Frontend: http://localhost:3000"
Write-Host "  Backend:  http://localhost:8000/api/v1/health"
Write-Host "  API Docs: http://localhost:8000/api/v1/docs"
Write-Host "Press Ctrl+C to stop both servers." -ForegroundColor Yellow

try {
    while (-not $BackendProc.HasExited -and -not $FrontendProc.HasExited) {
        Start-Sleep -Seconds 1
    }
}
finally {
    Write-Host "`n[INFO] Stopping Frontend and Backend..." -ForegroundColor Yellow
    if ($BackendProc -and -not $BackendProc.HasExited) { Stop-Process -Id $BackendProc.Id -Force -ErrorAction SilentlyContinue }
    if ($FrontendProc -and -not $FrontendProc.HasExited) { Stop-Process -Id $FrontendProc.Id -Force -ErrorAction SilentlyContinue }
}
