$ErrorActionPreference = "Stop"

# Move to script directory (project root)
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptDir

Write-Host "==> Ensuring Python virtual environment (.venv) exists..." -ForegroundColor Cyan
if (-not (Test-Path .\.venv)) {
  python -m venv .venv
}

$venvPy = Join-Path $scriptDir ".venv\\Scripts\\python.exe"

Write-Host "==> Upgrading pip/setuptools/wheel..." -ForegroundColor Cyan
& $venvPy -m pip install --upgrade pip setuptools wheel | Out-Host

Write-Host "==> Installing project requirements..." -ForegroundColor Cyan
& $venvPy -m pip install -r requirements.txt | Out-Host

# Default to LM Studio provider if not explicitly set
if (-not $env:LM_PROVIDER) { $env:LM_PROVIDER = "lmstudio" }
if (-not $env:LMSTUDIO_BASE_URL) { $env:LMSTUDIO_BASE_URL = "http://localhost:1234/v1" }
if (-not $env:LMSTUDIO_API_KEY) { $env:LMSTUDIO_API_KEY = "lm-studio" }
if (-not $env:LMSTUDIO_MODEL) { $env:LMSTUDIO_MODEL = "qwen2.5:7b-instruct" }

Write-Host "==> Provider: $($env:LM_PROVIDER)" -ForegroundColor Yellow
if ($env:LM_PROVIDER -eq "lmstudio") {
  # Quick reachability check on default LM Studio port (1234)
  $uri = [System.Uri]$env:LMSTUDIO_BASE_URL
  $port = $uri.Port
  if (-not $port) { $port = 1234 }
  Write-Host "==> Checking LM Studio server at $($env:LMSTUDIO_BASE_URL) ..." -ForegroundColor Cyan
  $reachable = $false
  try {
    $test = Test-NetConnection -ComputerName $uri.DnsSafeHost -Port $port -WarningAction SilentlyContinue
    $reachable = $test.TcpTestSucceeded
  } catch { $reachable = $false }

  if (-not $reachable) {
    Write-Warning "LM Studio API is not reachable at $($env:LMSTUDIO_BASE_URL)."
    # Try to start LM Studio if installed in common locations
    $lmCandidates = @(
      (Join-Path $env:LOCALAPPDATA "Programs/LM Studio/LM Studio.exe"),
      (Join-Path $env:ProgramFiles "LM Studio/LM Studio.exe"),
      (Join-Path ${env:ProgramFiles(x86)} "LM Studio/LM Studio.exe")
    )

    $lmExe = $lmCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($lmExe) {
      Write-Host "==> Launching LM Studio: $lmExe" -ForegroundColor Cyan
      Start-Process -FilePath $lmExe | Out-Null
      Start-Sleep -Seconds 3
    }

    Write-Host "Please: 1) Open LM Studio, 2) Start the OpenAI server (http://localhost:1234/v1), then press Enter to continue..." -ForegroundColor Yellow
    Read-Host | Out-Null
  }
}

Write-Host "==> Launching Jarvis..." -ForegroundColor Green
& $venvPy .\main.py

