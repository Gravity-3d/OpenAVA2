# MiniCPM-o-4.5 Setup Script for Windows 11
# Run this in PowerShell as Administrator

Write-Host "=== MiniCPM-o-4.5 Setup Script for Windows 11 ===" -ForegroundColor Cyan
Write-Host ""

# Check if running as Administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "WARNING: Not running as Administrator. Some operations may fail." -ForegroundColor Yellow
    Write-Host "Right-click PowerShell and select 'Run as Administrator'" -ForegroundColor Yellow
    Write-Host ""
}

# Step 0: Check prerequisites
Write-Host "Step 0: Checking prerequisites..." -ForegroundColor Green

# Check if Python 3.10 is installed
$pythonVersion = python --version 2>&1
if ($pythonVersion -match "Python 3.10") {
    Write-Host "✓ Python 3.10 detected: $pythonVersion" -ForegroundColor Green
} else {
    Write-Host "✗ Python 3.10 not found. Current version: $pythonVersion" -ForegroundColor Red
    Write-Host "Please install Python 3.10 from https://www.python.org/downloads/" -ForegroundColor Yellow
    exit 1
}

# Check if CUDA is installed
$nvcc = Get-Command nvcc -ErrorAction SilentlyContinue
if ($nvcc) {
    Write-Host "✓ CUDA detected: $($nvcc.Source)" -ForegroundColor Green
} else {
    Write-Host "✗ CUDA not found. Please install CUDA Toolkit 12.x" -ForegroundColor Yellow
    Write-Host "Download from: https://developer.nvidia.com/cuda-downloads" -ForegroundColor Yellow
}

# Check if CMake is installed
$cmake = Get-Command cmake -ErrorAction SilentlyContinue
if ($cmake) {
    Write-Host "✓ CMake detected: $($cmake.Source)" -ForegroundColor Green
} else {
    Write-Host "✗ CMake not found. Installing via winget..." -ForegroundColor Yellow
    winget install -e --id Kitware.CMake
}

# Check if Visual Studio Build Tools are installed
$vsWhere = "C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe"
if (Test-Path $vsWhere) {
    Write-Host "✓ Visual Studio Build Tools detected" -ForegroundColor Green
} else {
    Write-Host "✗ Visual Studio Build Tools not found" -ForegroundColor Yellow
    Write-Host "Download from: https://visualstudio.microsoft.com/downloads/" -ForegroundColor Yellow
    Write-Host "Install 'Desktop development with C++' workload" -ForegroundColor Yellow
}

Write-Host ""

# Step 1: Clone llama.cpp-omni
Write-Host "Step 1: Cloning llama.cpp-omni..." -ForegroundColor Green
if (-not (Test-Path "llama.cpp-omni")) {
    git clone https://github.com/tc-mb/llama.cpp-omni.git
    if ($LASTEXITCODE -ne 0) {
        Write-Host "✗ Failed to clone repository. Install git from: https://git-scm.com/download/win" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "llama.cpp-omni already exists, pulling latest changes..." -ForegroundColor Yellow
    Set-Location llama.cpp-omni
    git pull
    Set-Location ..
}

Write-Host ""

# Step 2: Build with CUDA support
Write-Host "Step 2: Building llama.cpp-omni with CUDA support..." -ForegroundColor Green
Set-Location llama.cpp-omni

# Create build directory
if (-not (Test-Path "build")) {
    New-Item -ItemType Directory -Path "build" | Out-Null
}
Set-Location build

# Configure with CMake (CUDA enabled)
Write-Host "Configuring CMake..." -ForegroundColor Cyan
cmake .. -DGGML_CUDA=ON -DCMAKE_BUILD_TYPE=Release

if ($LASTEXITCODE -ne 0) {
    Write-Host "✗ CMake configuration failed!" -ForegroundColor Red
    Write-Host "Make sure Visual Studio Build Tools and CUDA are installed" -ForegroundColor Yellow
    Set-Location ..\..
    exit 1
}

# Build
Write-Host "Building (this may take 5-10 minutes)..." -ForegroundColor Cyan
cmake --build . --config Release

if ($LASTEXITCODE -ne 0) {
    Write-Host "✗ Build failed!" -ForegroundColor Red
    Set-Location ..\..
    exit 1
}

Write-Host "✓ Build successful!" -ForegroundColor Green
Set-Location ..\..

Write-Host ""

# Step 3: Install Hugging Face CLI
Write-Host "Step 3: Installing Hugging Face CLI..." -ForegroundColor Green
python -m pip install --upgrade pip
python -m pip install huggingface-hub[cli]

Write-Host ""

# Step 4: Download models
Write-Host "Step 4: Downloading MiniCPM-o-4.5 models (~6-7GB total)..." -ForegroundColor Green
Write-Host "This will take some time depending on your internet speed..." -ForegroundColor Yellow

# Create models directory
if (-not (Test-Path "models\MiniCPM-o-4.5")) {
    New-Item -ItemType Directory -Path "models\MiniCPM-o-4.5" -Force | Out-Null
}

# Download main model (Q4_0 - 4.77GB)
Write-Host "Downloading main Q4_0 model (4.77GB)..." -ForegroundColor Cyan
huggingface-cli download openbmb/MiniCPM-o-4_5-gguf MiniCPM-o-4_5-Q4_0.gguf --local-dir models\MiniCPM-o-4.5 --local-dir-use-symlinks False

# Download audio encoder
Write-Host "Downloading audio encoder..." -ForegroundColor Cyan
huggingface-cli download openbmb/MiniCPM-o-4_5-gguf audio/MiniCPM-o-4_5-audio-F16.gguf --local-dir models\MiniCPM-o-4.5 --local-dir-use-symlinks False

# Download TTS models
Write-Host "Downloading TTS models..." -ForegroundColor Cyan
huggingface-cli download openbmb/MiniCPM-o-4_5-gguf tts/MiniCPM-o-4_5-tts-F16.gguf --local-dir models\MiniCPM-o-4.5 --local-dir-use-symlinks False
huggingface-cli download openbmb/MiniCPM-o-4_5-gguf tts/MiniCPM-o-4_5-projector-F16.gguf --local-dir models\MiniCPM-o-4.5 --local-dir-use-symlinks False

# Download token2wav components
Write-Host "Downloading token2wav components..." -ForegroundColor Cyan
huggingface-cli download openbmb/MiniCPM-o-4_5-gguf token2wav-gguf/encoder.gguf --local-dir models\MiniCPM-o-4.5 --local-dir-use-symlinks False
huggingface-cli download openbmb/MiniCPM-o-4_5-gguf token2wav-gguf/flow_matching.gguf --local-dir models\MiniCPM-o-4.5 --local-dir-use-symlinks False
huggingface-cli download openbmb/MiniCPM-o-4_5-gguf token2wav-gguf/flow_extra.gguf --local-dir models\MiniCPM-o-4.5 --local-dir-use-symlinks False
huggingface-cli download openbmb/MiniCPM-o-4_5-gguf token2wav-gguf/hifigan2.gguf --local-dir models\MiniCPM-o-4.5 --local-dir-use-symlinks False
huggingface-cli download openbmb/MiniCPM-o-4_5-gguf token2wav-gguf/prompt_cache.gguf --local-dir models\MiniCPM-o-4.5 --local-dir-use-symlinks False

Write-Host ""
Write-Host "=== Setup Complete! ===" -ForegroundColor Green
Write-Host ""
Write-Host "Total downloaded: ~6-7GB" -ForegroundColor Cyan
Write-Host "VRAM usage with Q4_0: ~6.3-6.8GB (fits RTX 4060!)" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Set up Python virtual environment (see README-Windows.md)" -ForegroundColor White
Write-Host "2. Run test_setup.ps1 to verify installation" -ForegroundColor White
Write-Host "3. Open project in PyCharm and configure interpreter" -ForegroundColor White
Write-Host ""
