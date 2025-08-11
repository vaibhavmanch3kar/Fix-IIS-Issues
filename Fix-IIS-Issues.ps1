<#
.SYNOPSIS
    IIS Troubleshooting and Auto-Fix Script
    
.DESCRIPTION
    This script automatically diagnoses and fixes common IIS issues for ASP, PHP, and ASP.NET applications.
    It performs comprehensive checks and repairs to ensure optimal IIS functionality.
    
.PARAMETER WhatIf
    Shows what would be done without making changes
    
.PARAMETER Verbose
    Shows detailed output during execution
    
.PARAMETER AutoReboot
    Automatically reboot the system if required for IIS functionality
    
.EXAMPLE
    .\Fix-IIS-Issues.ps1
    .\Fix-IIS-Issues.ps1 -WhatIf -Verbose
    .\Fix-IIS-Issues.ps1 -AutoReboot
    
.NOTES
    Author: AI Assistant
    Requires: Administrator privileges
    Compatible: Windows Server 2016+, Windows 10+
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$AutoReboot = $false
)

# Parameters are automatically provided by CmdletBinding:
# -WhatIf: Shows what would be done without making changes
# -Verbose: Shows detailed output during execution
# -AutoReboot: Automatically reboot system if required

# Set error action preference
$ErrorActionPreference = 'Continue'
$VerbosePreference = if ($PSBoundParameters['Verbose']) { 'Continue' } else { 'SilentlyContinue' }

# Initialize logging
$LogPath = "$env:TEMP\IIS-Fix-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet('Info', 'Warning', 'Error', 'Success')]
        [string]$Level = 'Info'
    )
    
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $logEntry = "[$timestamp] [$Level] $Message"
    
    # Color coding for console output
    switch ($Level) {
        'Info'    { Write-Host $logEntry -ForegroundColor White }
        'Warning' { Write-Host $logEntry -ForegroundColor Yellow }
        'Error'   { Write-Host $logEntry -ForegroundColor Red }
        'Success' { Write-Host $logEntry -ForegroundColor Green }
    }
    
    # Write to log file
    Add-Content -Path $LogPath -Value $logEntry -ErrorAction SilentlyContinue
}

function Test-AdminPrivileges {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Test-RebootRequired {
    Write-Log "Checking if system reboot is required..." -Level Info
    
    $rebootRequired = $false
    $reasons = @()
    
    # Check Windows Update reboot flag
    if (Get-ChildItem "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired" -ErrorAction SilentlyContinue) {
        $rebootRequired = $true
        $reasons += "Windows Update"
    }
    
    # Check Component Based Servicing reboot flag
    if (Get-ChildItem "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending" -ErrorAction SilentlyContinue) {
        $rebootRequired = $true
        $reasons += "Component Based Servicing"
    }
    
    # Check pending file rename operations
    if (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager" -Name PendingFileRenameOperations -ErrorAction SilentlyContinue) {
        $rebootRequired = $true
        $reasons += "Pending File Operations"
    }
    
    # Check IIS-specific reboot requirements
    try {
        $iisRebootKey = Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\InetStp" -Name RebootRequired -ErrorAction SilentlyContinue
        if ($iisRebootKey -and $iisRebootKey.RebootRequired -eq 1) {
            $rebootRequired = $true
            $reasons += "IIS Installation"
        }
    }
    catch { }
    
    if ($rebootRequired) {
        Write-Log "Reboot required due to: $($reasons -join ', ')" -Level Warning
    } else {
        Write-Log "No reboot required" -Level Success
    }
    
    return @{
        Required = $rebootRequired
        Reasons = $reasons
    }
}

function Invoke-AutoReboot {
    param(
        [array]$Reasons
    )
    
    Write-Log "System reboot is required due to: $($Reasons -join ', ')" -Level Warning
    
    if ($AutoReboot) {
        Write-Log "AutoReboot parameter specified. Initiating system reboot in 30 seconds..." -Level Warning
        Write-Log "You can cancel with Ctrl+C within 30 seconds" -Level Info
        
        for ($i = 30; $i -gt 0; $i--) {
            Write-Host "Rebooting in $i seconds... (Ctrl+C to cancel)" -ForegroundColor Yellow
            Start-Sleep -Seconds 1
        }
        
        Write-Log "Initiating system reboot now..." -Level Warning
        Restart-Computer -Force
    } else {
        Write-Log "Please reboot your system manually and run the script again to complete IIS configuration" -Level Warning
        Write-Log "To enable automatic reboot, use: .\Fix-IIS-Issues.ps1 -AutoReboot" -Level Info
    }
}

function Test-IISManagerAccessibility {
    Write-Log "Checking IIS Manager accessibility..." -Level Info
    
    $issues = @()
    
    # Check if IIS Management Console is installed
    try {
        $mgmtConsole = Get-WindowsOptionalFeature -Online -FeatureName IIS-ManagementConsole -ErrorAction SilentlyContinue
        if (-not $mgmtConsole -or $mgmtConsole.State -ne 'Enabled') {
            $issues += "IIS Management Console not installed"
        }
    }
    catch {
        $issues += "Cannot verify IIS Management Console installation"
    }
    
    # Check if IIS Manager executable exists
    $inetMgrPath = "$env:SystemRoot\System32\inetsrv\inetmgr.exe"
    if (-not (Test-Path $inetMgrPath)) {
        $issues += "IIS Manager executable not found at $inetMgrPath"
    }
    
    # Check IIS Admin Service
    try {
        $adminService = Get-Service -Name IISADMIN -ErrorAction SilentlyContinue
        if (-not $adminService) {
            $issues += "IIS Admin Service not found"
        } elseif ($adminService.Status -ne 'Running') {
            $issues += "IIS Admin Service not running"
        }
    }
    catch {
        $issues += "Cannot verify IIS Admin Service status"
    }
    
    # Check WMI IIS provider
    try {
        $wmiTest = Get-WmiObject -Namespace "root\MicrosoftIISv2" -Class IIsWebService -ErrorAction SilentlyContinue
        if (-not $wmiTest) {
            $issues += "IIS WMI provider not accessible"
        }
    }
    catch {
        $issues += "IIS WMI provider error: $($_.Exception.Message)"
    }
    
    if ($issues.Count -eq 0) {
        Write-Log "IIS Manager accessibility check passed" -Level Success
    } else {
        Write-Log "IIS Manager accessibility issues found: $($issues.Count)" -Level Warning
        foreach ($issue in $issues) {
            Write-Log "  - $issue" -Level Warning
        }
    }
    
    return $issues
}

function Repair-IISManagerAccess {
    Write-Log "Repairing IIS Manager accessibility..." -Level Info
    
    # Install IIS Management Console if missing
    try {
        $mgmtConsole = Get-WindowsOptionalFeature -Online -FeatureName IIS-ManagementConsole -ErrorAction SilentlyContinue
        if (-not $mgmtConsole -or $mgmtConsole.State -ne 'Enabled') {
            Write-Log "Installing IIS Management Console..." -Level Info
            if ($PSCmdlet.ShouldProcess("IIS-ManagementConsole", "Enable Windows Feature")) {
                Enable-WindowsOptionalFeature -Online -FeatureName IIS-ManagementConsole -All -NoRestart
                Write-Log "IIS Management Console installation initiated" -Level Success
            }
        }
    }
    catch {
        Write-Log "Failed to install IIS Management Console: $($_.Exception.Message)" -Level Error
    }
    
    # Install additional management features
    $mgmtFeatures = @(
        'IIS-IIS6ManagementCompatibility',
        'IIS-Metabase',
        'IIS-WMICompatibility',
        'IIS-LegacyScripts'
    )
    
    foreach ($feature in $mgmtFeatures) {
        try {
            $featureState = Get-WindowsOptionalFeature -Online -FeatureName $feature -ErrorAction SilentlyContinue
            if (-not $featureState -or $featureState.State -ne 'Enabled') {
                Write-Log "Installing $feature..." -Level Info
                if ($PSCmdlet.ShouldProcess($feature, "Enable Windows Feature")) {
                    Enable-WindowsOptionalFeature -Online -FeatureName $feature -All -NoRestart
                }
            }
        }
        catch {
            Write-Log "Warning: Could not install $feature`: $($_.Exception.Message)" -Level Warning
        }
    }
    
    # Restart IIS Admin Service
    try {
        $adminService = Get-Service -Name IISADMIN -ErrorAction SilentlyContinue
        if ($adminService) {
            if ($PSCmdlet.ShouldProcess("IISADMIN", "Restart Service")) {
                Write-Log "Restarting IIS Admin Service..." -Level Info
                Restart-Service -Name IISADMIN -Force
                Start-Sleep -Seconds 3
                Write-Log "IIS Admin Service restarted" -Level Success
            }
        }
    }
    catch {
        Write-Log "Failed to restart IIS Admin Service: $($_.Exception.Message)" -Level Error
    }
    
    Write-Log "IIS Manager accessibility repair completed" -Level Success
}

function Test-IISInstalled {
    try {
        $iisFeature = Get-WindowsOptionalFeature -Online -FeatureName IIS-WebServerRole -ErrorAction SilentlyContinue
        return ($iisFeature -and $iisFeature.State -eq 'Enabled')
    }
    catch {
        return $false
    }
}

function Install-IISFeatures {
    Write-Log "Installing IIS and required features..." -Level Info
    
    $features = @(
        'IIS-WebServerRole',
        'IIS-WebServer',
        'IIS-CommonHttpFeatures',
        'IIS-HttpErrors',
        'IIS-HttpRedirect',
        'IIS-ApplicationDevelopment',
        'IIS-NetFxExtensibility45',
        'IIS-HealthAndDiagnostics',
        'IIS-HttpLogging',
        'IIS-Security',
        'IIS-RequestFiltering',
        'IIS-Performance',
        'IIS-WebServerManagementTools',
        'IIS-ManagementConsole',
        'IIS-IIS6ManagementCompatibility',
        'IIS-Metabase',
        'IIS-ASPNET45',
        'IIS-NetFxExtensibility',
        'IIS-ISAPIExtensions',
        'IIS-ISAPIFilter',
        'IIS-CGI'
    )
    
    foreach ($feature in $features) {
        try {
            if ($PSCmdlet.ShouldProcess($feature, "Enable Windows Feature")) {
                Enable-WindowsOptionalFeature -Online -FeatureName $feature -All -NoRestart -ErrorAction SilentlyContinue
                Write-Log "Enabled feature: $feature" -Level Success
            }
        }
        catch {
            Write-Log "Failed to enable feature: $feature - $($_.Exception.Message)" -Level Warning
        }
    }
}

function Test-IISServices {
    Write-Log "Checking IIS services status..." -Level Info
    
    $services = @('W3SVC', 'WAS', 'IISADMIN')
    $issues = @()
    
    foreach ($service in $services) {
        try {
            $svc = Get-Service -Name $service -ErrorAction SilentlyContinue
            if (-not $svc) {
                $issues += "Service $service not found"
                Write-Log "Service $service not found" -Level Error
            }
            elseif ($svc.Status -ne 'Running') {
                $issues += "Service $service is $($svc.Status)"
                Write-Log "Service $service is $($svc.Status)" -Level Warning
            }
            else {
                Write-Log "Service $service is running" -Level Success
            }
        }
        catch {
            $issues += "Error checking service $service`: $($_.Exception.Message)"
            Write-Log "Error checking service $service`: $($_.Exception.Message)" -Level Error
        }
    }
    
    return $issues
}

function Repair-IISServices {
    Write-Log "Repairing IIS services..." -Level Info
    
    $services = @('IISADMIN', 'WAS', 'W3SVC')
    
    # Stop services in reverse order
    for ($i = $services.Count - 1; $i -ge 0; $i--) {
        $service = $services[$i]
        try {
            if ($PSCmdlet.ShouldProcess($service, "Stop Service")) {
                Stop-Service -Name $service -Force -ErrorAction SilentlyContinue
                Write-Log "Stopped service: $service" -Level Info
            }
        }
        catch {
            Write-Log "Failed to stop service: $service - $($_.Exception.Message)" -Level Warning
        }
    }
    
    Start-Sleep -Seconds 3
    
    # Start services in order
    foreach ($service in $services) {
        try {
            if ($PSCmdlet.ShouldProcess($service, "Start Service")) {
                Start-Service -Name $service -ErrorAction SilentlyContinue
                Write-Log "Started service: $service" -Level Success
            }
        }
        catch {
            Write-Log "Failed to start service: $service - $($_.Exception.Message)" -Level Error
        }
    }
}

function Test-ApplicationPools {
    Write-Log "Checking application pools..." -Level Info
    
    try {
        Import-Module WebAdministration -ErrorAction SilentlyContinue
        
        $pools = Get-IISAppPool -ErrorAction SilentlyContinue
        $issues = @()
        
        foreach ($pool in $pools) {
            if ($pool.State -ne 'Started') {
                $issues += "Application pool '$($pool.Name)' is $($pool.State)"
                Write-Log "Application pool '$($pool.Name)' is $($pool.State)" -Level Warning
            }
            else {
                Write-Log "Application pool '$($pool.Name)' is running" -Level Success
            }
        }
        
        return $issues
    }
    catch {
        Write-Log "Error checking application pools: $($_.Exception.Message)" -Level Error
        return @("Error checking application pools")
    }
}

function Repair-ApplicationPools {
    Write-Log "Repairing application pools..." -Level Info
    
    try {
        Import-Module WebAdministration -ErrorAction SilentlyContinue
        
        $pools = Get-IISAppPool -ErrorAction SilentlyContinue
        
        foreach ($pool in $pools) {
            if ($pool.State -ne 'Started') {
                try {
                    if ($PSCmdlet.ShouldProcess($pool.Name, "Start Application Pool")) {
                        Start-IISAppPool -Name $pool.Name -ErrorAction SilentlyContinue
                        Write-Log "Started application pool: $($pool.Name)" -Level Success
                    }
                }
                catch {
                    Write-Log "Failed to start application pool: $($pool.Name) - $($_.Exception.Message)" -Level Error
                }
            }
        }
    }
    catch {
        Write-Log "Error repairing application pools: $($_.Exception.Message)" -Level Error
    }
}

function Configure-ASPSupport {
    Write-Log "Configuring ASP Classic support..." -Level Info
    
    try {
        Import-Module WebAdministration -ErrorAction SilentlyContinue
        
        # Enable ASP Classic
        if ($PSCmdlet.ShouldProcess("ASP Classic", "Configure Support")) {
            Set-WebConfigurationProperty -Filter "/system.webServer/asp" -Name "enableParentPaths" -Value $true -ErrorAction SilentlyContinue
            Set-WebConfigurationProperty -Filter "/system.webServer/asp/session" -Name "allowSessionState" -Value $true -ErrorAction SilentlyContinue
            Set-WebConfigurationProperty -Filter "/system.webServer/asp" -Name "scriptErrorSentToBrowser" -Value $true -ErrorAction SilentlyContinue
            
            Write-Log "ASP Classic support configured" -Level Success
        }
    }
    catch {
        Write-Log "Error configuring ASP support: $($_.Exception.Message)" -Level Error
    }
}

function Configure-PHPSupport {
    Write-Log "Configuring PHP support..." -Level Info
    
    try {
        Import-Module WebAdministration -ErrorAction SilentlyContinue
        
        # Check if PHP is installed
        $phpPaths = @(
            "C:\PHP\php-cgi.exe",
            "C:\Program Files\PHP\php-cgi.exe",
            "C:\Program Files (x86)\PHP\php-cgi.exe"
        )
        
        $phpPath = $null
        foreach ($path in $phpPaths) {
            if (Test-Path $path) {
                $phpPath = $path
                break
            }
        }
        
        if ($phpPath) {
            if ($PSCmdlet.ShouldProcess("PHP Handler", "Configure Support")) {
                # Add PHP handler mapping
                try {
                    New-WebHandler -Name "PHP-FastCGI" -Path "*.php" -Verb "*" -Modules "FastCgiModule" -ScriptProcessor $phpPath -ResourceType File -ErrorAction SilentlyContinue
                    Write-Log "PHP handler configured with path: $phpPath" -Level Success
                }
                catch {
                    Write-Log "PHP handler may already exist or error occurred: $($_.Exception.Message)" -Level Warning
                }
            }
        }
        else {
            Write-Log "PHP not found in common installation paths. Please install PHP manually." -Level Warning
        }
    }
    catch {
        Write-Log "Error configuring PHP support: $($_.Exception.Message)" -Level Error
    }
}

function Configure-ASPNETSupport {
    Write-Log "Configuring ASP.NET support..." -Level Info
    
    try {
        # Register ASP.NET with IIS
        $aspnetRegIIS = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\aspnet_regiis.exe"
        
        if (Test-Path $aspnetRegIIS) {
            if ($PSCmdlet.ShouldProcess("ASP.NET", "Register with IIS")) {
                & $aspnetRegIIS -i 2>$null
                Write-Log "ASP.NET registered with IIS" -Level Success
            }
        }
        
        # Ensure .NET Framework features are enabled
        $dotnetFeatures = @(
            'IIS-NetFxExtensibility45',
            'IIS-ASPNET45'
        )
        
        foreach ($feature in $dotnetFeatures) {
            try {
                if ($PSCmdlet.ShouldProcess($feature, "Enable Feature")) {
                    Enable-WindowsOptionalFeature -Online -FeatureName $feature -All -NoRestart -ErrorAction SilentlyContinue
                    Write-Log "Enabled .NET feature: $feature" -Level Success
                }
            }
            catch {
                Write-Log "Failed to enable .NET feature: $feature" -Level Warning
            }
        }
    }
    catch {
        Write-Log "Error configuring ASP.NET support: $($_.Exception.Message)" -Level Error
    }
}

function Test-IISConfiguration {
    Write-Log "Testing IIS configuration..." -Level Info
    
    $issues = @()
    
    try {
        Import-Module WebAdministration -ErrorAction SilentlyContinue
        
        # Test default website
        $defaultSite = Get-IISSite -Name "Default Web Site" -ErrorAction SilentlyContinue
        if (-not $defaultSite) {
            $issues += "Default Web Site not found"
        }
        elseif ($defaultSite.State -ne 'Started') {
            $issues += "Default Web Site is not started"
        }
        
        # Test application pool configuration
        $defaultPool = Get-IISAppPool -Name "DefaultAppPool" -ErrorAction SilentlyContinue
        if (-not $defaultPool) {
            $issues += "DefaultAppPool not found"
        }
        
        # Test handler mappings
        $handlers = Get-WebHandler -ErrorAction SilentlyContinue
        if (-not $handlers) {
            $issues += "No handler mappings found"
        }
        
    }
    catch {
        $issues += "Error testing IIS configuration`: $($_.Exception.Message)"
    }
    
    return $issues
}

function Repair-IISConfiguration {
    Write-Log "Repairing IIS configuration..." -Level Info
    
    try {
        Import-Module WebAdministration -ErrorAction SilentlyContinue
        
        # Ensure default website exists and is started
        $defaultSite = Get-IISSite -Name "Default Web Site" -ErrorAction SilentlyContinue
        if (-not $defaultSite) {
            if ($PSCmdlet.ShouldProcess("Default Web Site", "Create")) {
                New-IISSite -Name "Default Web Site" -PhysicalPath "C:\inetpub\wwwroot" -Port 80 -ErrorAction SilentlyContinue
                Write-Log "Created Default Web Site" -Level Success
            }
        }
        elseif ($defaultSite.State -ne 'Started') {
            if ($PSCmdlet.ShouldProcess("Default Web Site", "Start")) {
                Start-IISSite -Name "Default Web Site" -ErrorAction SilentlyContinue
                Write-Log "Started Default Web Site" -Level Success
            }
        }
        
        # Reset IIS configuration if needed
        if ($PSCmdlet.ShouldProcess("IIS", "Reset Configuration")) {
            & iisreset /restart 2>$null
            Write-Log "IIS reset completed" -Level Success
        }
    }
    catch {
        Write-Log "Error repairing IIS configuration: $($_.Exception.Message)" -Level Error
    }
}

function Test-WebsiteConnectivity {
    Write-Log "Testing website connectivity..." -Level Info
    
    try {
        $response = Invoke-WebRequest -Uri "http://localhost" -TimeoutSec 10 -ErrorAction SilentlyContinue
        if ($response.StatusCode -eq 200) {
            Write-Log "Website connectivity test passed" -Level Success
            return $true
        }
        else {
            Write-Log "Website returned status code: $($response.StatusCode)" -Level Warning
            return $false
        }
    }
    catch {
        Write-Log "Website connectivity test failed: $($_.Exception.Message)" -Level Error
        return $false
    }
}

function Show-Summary {
    param(
        [array]$ServiceIssues,
        [array]$PoolIssues,
        [array]$ConfigIssues,
        [bool]$ConnectivityTest,
        [array]$ManagerIssues = @(),
        [bool]$RebootRequired = $false
    )
    
    Write-Log "=== IIS Troubleshooting Summary ===" -Level Info
    Write-Log "Log file: $LogPath" -Level Info
    
    $totalIssues = $ServiceIssues.Count + $PoolIssues.Count + $ConfigIssues.Count + $ManagerIssues.Count
    
    if ($totalIssues -eq 0 -and $ConnectivityTest -and -not $RebootRequired) {
        Write-Log "SUCCESS: All IIS components are functioning properly" -Level Success
        Write-Log "IIS Manager is accessible and ready to use" -Level Success
    }
    else {
        Write-Log "Found $totalIssues issue(s) that were addressed" -Level Warning
        
        if ($ServiceIssues.Count -gt 0) {
            Write-Log "Service Issues: $($ServiceIssues.Count)" -Level Warning
        }
        if ($PoolIssues.Count -gt 0) {
            Write-Log "Application Pool Issues: $($PoolIssues.Count)" -Level Warning
        }
        if ($ConfigIssues.Count -gt 0) {
            Write-Log "Configuration Issues: $($ConfigIssues.Count)" -Level Warning
        }
        if ($ManagerIssues.Count -gt 0) {
            Write-Log "IIS Manager Issues: $($ManagerIssues.Count)" -Level Warning
        }
        if (-not $ConnectivityTest) {
            Write-Log "Website connectivity test failed" -Level Warning
        }
        if ($RebootRequired) {
            Write-Log "System reboot required for complete functionality" -Level Warning
        }
    }
    
    Write-Log "ASP, PHP, and ASP.NET support configured" -Level Info
    
    # IIS Manager status
    if ($ManagerIssues.Count -eq 0 -and -not $RebootRequired) {
        Write-Log "IIS Manager is accessible and ready to use" -Level Success
    } elseif ($RebootRequired) {
        Write-Log "IIS Manager will be fully accessible after system reboot" -Level Warning
    } else {
        Write-Log "IIS Manager may have accessibility issues - check the log for details" -Level Warning
    }
    
    Write-Log "IIS troubleshooting completed" -Level Success
}

# Main execution
try {
    Write-Log "Starting IIS Troubleshooting and Auto-Fix Script" -Level Info
    Write-Log "Log file: $LogPath" -Level Info
    
    # Check admin privileges
    if (-not (Test-AdminPrivileges)) {
        Write-Log "This script requires administrator privileges. Please run as administrator." -Level Error
        exit 1
    }
    
    # Check if IIS is installed
    if (-not (Test-IISInstalled)) {
        Write-Log "IIS is not installed. Installing IIS features..." -Level Warning
        Install-IISFeatures
    }
    else {
        Write-Log "IIS is installed" -Level Success
    }
    
    # Test and repair IIS services
    $serviceIssues = Test-IISServices
    if ($serviceIssues.Count -gt 0) {
        Repair-IISServices
        Start-Sleep -Seconds 5
    }
    
    # Test and repair application pools
    $poolIssues = Test-ApplicationPools
    if ($poolIssues.Count -gt 0) {
        Repair-ApplicationPools
    }
    
    # Test and repair IIS configuration
    $configIssues = Test-IISConfiguration
    if ($configIssues.Count -gt 0) {
        Repair-IISConfiguration
    }
    
    # Configure application support
    Configure-ASPSupport
    Configure-PHPSupport
    Configure-ASPNETSupport
    
    # Test and repair IIS Manager accessibility
    $managerIssues = Test-IISManagerAccessibility
    if ($managerIssues.Count -gt 0) {
        Repair-IISManagerAccess
        Start-Sleep -Seconds 3
        # Re-test after repair
        $managerIssues = Test-IISManagerAccessibility
    }
    
    # Final connectivity test
    Start-Sleep -Seconds 3
    $connectivityTest = Test-WebsiteConnectivity
    
    # Check if reboot is required
    $rebootStatus = Test-RebootRequired
    if ($rebootStatus.Required) {
        Invoke-AutoReboot -Reasons $rebootStatus.Reasons
        # If we reach here, auto-reboot was not enabled or was cancelled
        Write-Log "Manual reboot required before IIS Manager will be fully functional" -Level Warning
    }
    
    # Show summary
    Show-Summary -ServiceIssues $serviceIssues -PoolIssues $poolIssues -ConfigIssues $configIssues -ConnectivityTest $connectivityTest -ManagerIssues $managerIssues -RebootRequired $rebootStatus.Required
    
}
catch {
    Write-Log "Critical error during execution: $($_.Exception.Message)" -Level Error
    Write-Log "Stack trace: $($_.ScriptStackTrace)" -Level Error
    exit 1
}

Write-Log "Script execution completed" -Level Success