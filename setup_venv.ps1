# Setup Python Virtual Environment for MiniCPM-o-4.5
# Run this in PowerShell

Write-Host "=== Setting up Python Virtual Environment ===" -ForegroundColor Cyan
Write-Host ""

# Check Python version
$pythonVersion = python --version 2>&1
Write-Host "Python version: $pythonVersion" -ForegroundColor Green

# Create virtual environment
Write-Host "Creating virtual environment 'venv'..." -ForegroundColor Cyan
python -m venv venv

if ($LASTEXITCODE -ne 0) {
    Write-Host "✗ Failed to create virtual environment" -ForegroundColor Red
    exit 1
}

Write-Host "✓ Virtual environment created" -ForegroundColor Green
Write-Host ""

# Activate virtual environment
Write-Host "Activating virtual environment..." -ForegroundColor Cyan
.\venv\Scripts\Activate.ps1

# Upgrade pip
Write-Host "Upgrading pip..." -ForegroundColor Cyan
python -m pip install --upgrade pip

# Install dependencies
Write-Host ""
Write-Host "Installing required packages..." -ForegroundColor Cyan
Write-Host ""

# Core dependencies
pip install huggingface-hub
pip install numpy
pip install soundfile
pip install wave

# Optional but recommended
pip install python-dotenv

Write-Host ""
Write-Host "=== Virtual Environment Setup Complete! ===" -ForegroundColor Green
Write-Host ""
Write-Host "Virtual environment location: $(Get-Location)\venv" -ForegroundColor Cyan
Write-Host "Python interpreter: $(Get-Location)\venv\Scripts\python.exe" -ForegroundColor Cyan
Write-Host ""
Write-Host "To activate in future PowerShell sessions:" -ForegroundColor Yellow
Write-Host "  .\venv\Scripts\Activate.ps1" -ForegroundColor White
Write-Host ""
Write-Host "To activate in Command Prompt:" -ForegroundColor Yellow
Write-Host "  .\venv\Scripts\activate.bat" -ForegroundColor White
Write-Host ""
Write-Host "To deactivate:" -ForegroundColor Yellow
Write-Host "  deactivate" -ForegroundColor White
Write-Host ""
Write-Host "PyCharm Configuration:" -ForegroundColor Yellow
Write-Host "  File > Settings > Project > Python Interpreter" -ForegroundColor White
Write-Host "  Add Interpreter > Existing > $(Get-Location)\venv\Scripts\python.exe" -ForegroundColor White
Write-Host ""
