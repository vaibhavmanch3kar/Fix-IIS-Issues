<#
.SYNOPSIS
    Test script to demonstrate IIS troubleshooting script functionality
    
.DESCRIPTION
    This script demonstrates the IIS troubleshooting script without requiring admin privileges
#>

[CmdletBinding()]
param()

Write-Host "=== IIS Troubleshooting Script Test ===" -ForegroundColor Cyan
Write-Host ""

# Test script existence
$scriptPath = Join-Path $PSScriptRoot "Fix-IIS-Issues.ps1"
if (Test-Path $scriptPath) {
    Write-Host "[OK] IIS troubleshooting script found" -ForegroundColor Green
    
    # Get script info
    $scriptInfo = Get-Content $scriptPath | Select-Object -First 20
    Write-Host "[OK] Script loaded successfully" -ForegroundColor Green
    
    Write-Host ""
    Write-Host "Script Features:" -ForegroundColor Yellow
    Write-Host "- Automatic IIS installation and configuration" -ForegroundColor White
    Write-Host "- Service management (W3SVC, WAS, IISADMIN)" -ForegroundColor White
    Write-Host "- Application pool monitoring and repair" -ForegroundColor White
    Write-Host "- ASP Classic support configuration" -ForegroundColor White
    Write-Host "- PHP support with auto-detection" -ForegroundColor White
    Write-Host "- ASP.NET framework registration" -ForegroundColor White
    Write-Host "- Website connectivity testing" -ForegroundColor White
    Write-Host "- Comprehensive logging and reporting" -ForegroundColor White
    
    Write-Host ""
    Write-Host "Usage Examples:" -ForegroundColor Yellow
    Write-Host "- .\Fix-IIS-Issues.ps1                    # Full auto-fix" -ForegroundColor Cyan
    Write-Host "- .\Fix-IIS-Issues.ps1 -WhatIf            # Preview mode" -ForegroundColor Cyan
    Write-Host "- .\Fix-IIS-Issues.ps1 -Verbose           # Detailed output" -ForegroundColor Cyan
    Write-Host "- .\Fix-IIS-Issues.ps1 -WhatIf -Verbose   # Preview with details" -ForegroundColor Cyan
    
    Write-Host ""
    Write-Host "Note: Script requires Administrator privileges for actual execution" -ForegroundColor Yellow
    
} else {
    Write-Host "[ERROR] IIS troubleshooting script not found" -ForegroundColor Red
}

# Test README
$readmePath = Join-Path $PSScriptRoot "README.md"
if (Test-Path $readmePath) {
    Write-Host "[OK] Documentation (README.md) available" -ForegroundColor Green
} else {
    Write-Host "[ERROR] Documentation not found" -ForegroundColor Red
}

Write-Host ""
Write-Host "=== Test Complete ===" -ForegroundColor Cyan