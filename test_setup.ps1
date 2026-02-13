# Test Setup Script for MiniCPM-o-4.5 on Windows
# Verifies all components are correctly installed

Write-Host "=== MiniCPM-o-4.5 Setup Verification ===" -ForegroundColor Cyan
Write-Host ""

$allGood = $true

# Function to check file exists
function Test-FileExists {
    param([string]$Path, [string]$Description)
    
    if (Test-Path $Path) {
        Write-Host "✓ $Description" -ForegroundColor Green
        return $true
    } else {
        Write-Host "✗ $Description - NOT FOUND" -ForegroundColor Red
        Write-Host "  Expected: $Path" -ForegroundColor Yellow
        return $false
    }
}

# Function to check command availability
function Test-Command {
    param([string]$Command, [string]$Description)
    
    $cmd = Get-Command $Command -ErrorAction SilentlyContinue
    if ($cmd) {
        Write-Host "✓ $Description" -ForegroundColor Green
        return $true
    } else {
        Write-Host "✗ $Description - NOT FOUND" -ForegroundColor Red
        return $false
    }
}

Write-Host "1. Checking Prerequisites..." -ForegroundColor Yellow
Write-Host ""

# Check Python
$pythonVersion = python --version 2>&1
if ($pythonVersion -match "Python 3.10") {
    Write-Host "✓ Python 3.10: $pythonVersion" -ForegroundColor Green
} else {
    Write-Host "✗ Python 3.10 not found: $pythonVersion" -ForegroundColor Red
    $allGood = $false
}

# Check CUDA
$nvcc = Get-Command nvcc -ErrorAction SilentlyContinue
if ($nvcc) {
    Write-Host "✓ CUDA Toolkit installed" -ForegroundColor Green
} else {
    Write-Host "⚠ CUDA Toolkit not in PATH (may still work)" -ForegroundColor Yellow
}

# Check CMake
if (Test-Command "cmake" "CMake") {
    # OK
} else {
    $allGood = $false
}

# Check Git
if (Test-Command "git" "Git") {
    # OK
} else {
    $allGood = $false
}

Write-Host ""
Write-Host "2. Checking llama.cpp-omni build..." -ForegroundColor Yellow
Write-Host ""

# Check if repo exists
if (-not (Test-Path "llama.cpp-omni")) {
    Write-Host "✗ llama.cpp-omni directory not found" -ForegroundColor Red
    Write-Host "  Run: .\setup_minicpm_omni.ps1" -ForegroundColor Yellow
    $allGood = $false
} else {
    Write-Host "✓ llama.cpp-omni directory exists" -ForegroundColor Green
    
    # Check for executable (Release build)
    $exePath = "llama.cpp-omni\build\bin\Release\llama-omni-cli.exe"
    if (Test-Path $exePath) {
        Write-Host "✓ llama-omni-cli.exe (Release)" -ForegroundColor Green
        
        # Get file size
        $exeSize = (Get-Item $exePath).Length / 1MB
        Write-Host "  Size: $([math]::Round($exeSize, 2)) MB" -ForegroundColor Cyan
    } else {
        # Try Debug build
        $exePath = "llama.cpp-omni\build\bin\Debug\llama-omni-cli.exe"
        if (Test-Path $exePath) {
            Write-Host "✓ llama-omni-cli.exe (Debug)" -ForegroundColor Green
            Write-Host "  Note: Release build recommended for performance" -ForegroundColor Yellow
        } else {
            Write-Host "✗ llama-omni-cli.exe not found" -ForegroundColor Red
            Write-Host "  Run: .\setup_minicpm_omni.ps1" -ForegroundColor Yellow
            $allGood = $false
        }
    }
}

Write-Host ""
Write-Host "3. Checking Model Files..." -ForegroundColor Yellow
Write-Host ""

# Check main model
$modelPath = "models\MiniCPM-o-4.5\MiniCPM-o-4_5-Q4_0.gguf"
if (Test-FileExists $modelPath "Main model (Q4_0)") {
    $modelSize = (Get-Item $modelPath).Length / 1GB
    $expectedSize = 4.77
    Write-Host "  Size: $([math]::Round($modelSize, 2)) GB" -ForegroundColor Cyan
    
    if ([math]::Abs($modelSize - $expectedSize) -lt 0.1) {
        Write-Host "  ✓ Size looks correct (~4.77GB)" -ForegroundColor Green
    } else {
        Write-Host "  ⚠ Size mismatch. Expected ~4.77GB, got $([math]::Round($modelSize, 2)) GB" -ForegroundColor Yellow
        Write-Host "  File may be corrupted. Consider re-downloading." -ForegroundColor Yellow
    }
} else {
    $allGood = $false
}

# Check audio components
Write-Host ""
$audioFiles = @(
    "models\MiniCPM-o-4.5\audio\MiniCPM-o-4_5-audio-F16.gguf",
    "models\MiniCPM-o-4.5\tts\MiniCPM-o-4_5-tts-F16.gguf",
    "models\MiniCPM-o-4.5\tts\MiniCPM-o-4_5-projector-F16.gguf"
)

foreach ($file in $audioFiles) {
    if (-not (Test-FileExists $file (Split-Path $file -Leaf))) {
        $allGood = $false
    }
}

# Check token2wav components
Write-Host ""
$token2wavFiles = @(
    "models\MiniCPM-o-4.5\token2wav-gguf\encoder.gguf",
    "models\MiniCPM-o-4.5\token2wav-gguf\flow_matching.gguf",
    "models\MiniCPM-o-4.5\token2wav-gguf\flow_extra.gguf",
    "models\MiniCPM-o-4.5\token2wav-gguf\hifigan2.gguf",
    "models\MiniCPM-o-4.5\token2wav-gguf\prompt_cache.gguf"
)

$token2wavOk = $true
foreach ($file in $token2wavFiles) {
    if (-not (Test-FileExists $file (Split-Path $file -Leaf))) {
        $token2wavOk = $false
        $allGood = $false
    }
}

if ($token2wavOk) {
    Write-Host ""
    Write-Host "✓ All token2wav components present (audio generation will work)" -ForegroundColor Green
}

Write-Host ""
Write-Host "4. Checking Python Environment..." -ForegroundColor Yellow
Write-Host ""

# Check venv
if (Test-Path "venv") {
    Write-Host "✓ Virtual environment exists" -ForegroundColor Green
    
    # Check Python in venv
    $venvPython = "venv\Scripts\python.exe"
    if (Test-Path $venvPython) {
        Write-Host "✓ Python executable in venv" -ForegroundColor Green
        
        # Get venv Python version
        $venvVersion = & $venvPython --version 2>&1
        Write-Host "  Version: $venvVersion" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Python executable missing from venv" -ForegroundColor Red
        $allGood = $false
    }
} else {
    Write-Host "⚠ Virtual environment not found" -ForegroundColor Yellow
    Write-Host "  Run: .\setup_venv.ps1" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "5. Checking GPU..." -ForegroundColor Yellow
Write-Host ""

# Check NVIDIA GPU
$nvidiaSmi = Get-Command nvidia-smi -ErrorAction SilentlyContinue
if ($nvidiaSmi) {
    Write-Host "✓ nvidia-smi found, checking GPU..." -ForegroundColor Green
    
    # Run nvidia-smi
    $gpuInfo = nvidia-smi --query-gpu=name,memory.total --format=csv,noheader 2>&1
    if ($gpuInfo) {
        Write-Host "  GPU: $gpuInfo" -ForegroundColor Cyan
        
        # Check if RTX 4060
        if ($gpuInfo -match "4060") {
            Write-Host "  ✓ RTX 4060 detected!" -ForegroundColor Green
        }
    }
} else {
    Write-Host "⚠ nvidia-smi not found" -ForegroundColor Yellow
    Write-Host "  GPU may still work, but cannot verify" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "6. Checking Project Files..." -ForegroundColor Yellow
Write-Host ""

# Check Python script
if (Test-FileExists "voice_assistant_windows.py" "Voice assistant script") {
    # OK
} else {
    $allGood = $false
}

Write-Host ""
Write-Host "=" * 60 -ForegroundColor Cyan
Write-Host ""

if ($allGood) {
    Write-Host "✓ ALL CHECKS PASSED!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Setup is complete and ready to use!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Yellow
    Write-Host "1. Open PyCharm and configure the Python interpreter" -ForegroundColor White
    Write-Host "2. Run: python voice_assistant_windows.py" -ForegroundColor White
    Write-Host "3. Test with Example 1 (Text Chat) first" -ForegroundColor White
    Write-Host ""
    Write-Host "For PyCharm setup:" -ForegroundColor Yellow
    Write-Host "  File > Settings > Project > Python Interpreter" -ForegroundColor White
    Write-Host "  Add Interpreter > Existing > $(Get-Location)\venv\Scripts\python.exe" -ForegroundColor White
    Write-Host ""
} else {
    Write-Host "✗ SOME CHECKS FAILED" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please fix the issues above before proceeding." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Common fixes:" -ForegroundColor Yellow
    Write-Host "- Missing models: Run .\setup_minicpm_omni.ps1" -ForegroundColor White
    Write-Host "- Missing venv: Run .\setup_venv.ps1" -ForegroundColor White
    Write-Host "- Missing prerequisites: Install CUDA, Visual Studio Build Tools" -ForegroundColor White
    Write-Host ""
}

Write-Host "Detailed logs saved to: setup_verification.log" -ForegroundColor Cyan

# Save results to log file
$logContent = @"
MiniCPM-o-4.5 Setup Verification
Generated: $(Get-Date)
Status: $(if ($allGood) { "PASSED" } else { "FAILED" })

Python: $pythonVersion
CUDA: $(if ($nvcc) { "Found" } else { "Not in PATH" })
GPU: $(if ($nvidiaSmi) { $gpuInfo } else { "Cannot detect" })

For full details, re-run this script.
"@

$logContent | Out-File -FilePath "setup_verification.log" -Encoding UTF8

Write-Host ""
