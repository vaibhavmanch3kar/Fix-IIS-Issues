# IIS Troubleshooting and Auto-Fix Script

A comprehensive PowerShell script that automatically diagnoses and fixes common IIS (Internet Information Services) issues, with full support for ASP Classic, PHP, and ASP.NET applications.

## Features

### 🔧 **Automatic IIS Installation**
- Installs IIS and all required features if not present
- Enables essential IIS components:
  - Web Server Role
  - Application Development features
  - .NET Framework extensions
  - Management tools
  - CGI and ISAPI support

### 🚀 **Service Management**
- Monitors critical IIS services:
  - **W3SVC** (World Wide Web Publishing Service)
  - **WAS** (Windows Process Activation Service)
  - **IISADMIN** (IIS Admin Service)
- Automatically restarts failed services
- Proper service startup sequence management

### 🏊 **Application Pool Management**
- Detects stopped or failed application pools
- Automatically restarts application pools
- Monitors DefaultAppPool and custom pools
- Ensures optimal pool configuration

### 🌐 **Multi-Technology Support**

#### **ASP Classic Support**
- Enables parent paths
- Configures session state
- Sets up error reporting
- Optimizes ASP settings

#### **PHP Support**
- Auto-detects PHP installations in common paths:
  - `C:\PHP\`
  - `C:\Program Files\PHP\`
  - `C:\Program Files (x86)\PHP\`
- Configures FastCGI handler mappings
- Sets up proper PHP-IIS integration

#### **ASP.NET Support**
- Registers ASP.NET with IIS
- Enables .NET Framework features
- Configures handler mappings
- Supports .NET Framework 4.5+

### 🔍 **Comprehensive Diagnostics**
- Service status verification
- Application pool health checks
- Configuration validation
- Website connectivity testing
- Handler mapping verification

### 🛠️ **Auto-Repair Capabilities**
- Service restart and recovery
- Application pool restoration
- Default website creation/repair
- IIS configuration reset
- Handler mapping restoration

### 📊 **Detailed Logging**
- Comprehensive log file generation
- Color-coded console output
- Timestamped entries
- Error tracking and reporting

## Requirements

- **Operating System**: Windows Server 2016+ or Windows 10+
- **Privileges**: Administrator rights required
- **PowerShell**: Version 5.0 or higher
- **Optional**: PHP installation for PHP support

## Usage

### Basic Execution
```powershell
# Run the script with full auto-fix
.\Fix-IIS-Issues.ps1
```

### Preview Mode (Recommended First Run)
```powershell
# See what would be done without making changes
.\Fix-IIS-Issues.ps1 -WhatIf
```

### Verbose Output
```powershell
# Get detailed information during execution
.\Fix-IIS-Issues.ps1 -Verbose
```

### Combined Options
```powershell
# Preview with detailed output
.\Fix-IIS-Issues.ps1 -WhatIf -Verbose
```

## What the Script Does

### 1. **Initial Checks**
- Verifies administrator privileges
- Checks IIS installation status
- Installs IIS if missing

### 2. **Service Diagnostics**
- Tests all critical IIS services
- Identifies stopped or failed services
- Performs service restart sequence

### 3. **Application Pool Management**
- Scans all application pools
- Identifies stopped pools
- Restarts failed pools

### 4. **Configuration Repair**
- Validates IIS configuration
- Repairs Default Web Site
- Resets IIS if necessary

### 5. **Technology Configuration**
- Sets up ASP Classic support
- Configures PHP integration (if installed)
- Registers ASP.NET framework

### 6. **Connectivity Testing**
- Tests localhost connectivity
- Validates website response
- Reports accessibility status

## Common Issues Fixed

### ❌ **Service Issues**
- IIS services not running
- Service startup failures
- Service dependency problems

### ❌ **Application Pool Problems**
- Stopped application pools
- Pool recycling issues
- Identity configuration problems

### ❌ **Configuration Issues**
- Missing Default Web Site
- Corrupted IIS configuration
- Handler mapping problems

### ❌ **Technology-Specific Issues**
- ASP Classic not working
- PHP scripts not executing
- ASP.NET applications failing

## Output and Logging

### Console Output
- **Green**: Success messages
- **Yellow**: Warning messages
- **Red**: Error messages
- **White**: Information messages

### Log File
- Location: `%TEMP%\IIS-Fix-YYYYMMDD-HHMMSS.log`
- Contains detailed execution log
- Includes timestamps and error details
- Useful for troubleshooting

## Example Output

```
[2024-01-15 10:30:15] [Info] Starting IIS Troubleshooting and Auto-Fix Script
[2024-01-15 10:30:16] [Success] IIS is installed
[2024-01-15 10:30:17] [Success] Service W3SVC is running
[2024-01-15 10:30:17] [Success] Service WAS is running
[2024-01-15 10:30:17] [Success] Service IISADMIN is running
[2024-01-15 10:30:18] [Success] Application pool 'DefaultAppPool' is running
[2024-01-15 10:30:19] [Success] ASP Classic support configured
[2024-01-15 10:30:20] [Success] PHP handler configured with path: C:\PHP\php-cgi.exe
[2024-01-15 10:30:21] [Success] ASP.NET registered with IIS
[2024-01-15 10:30:22] [Success] Website connectivity test passed
[2024-01-15 10:30:23] [Success] ✓ All IIS components are functioning properly
```

## Troubleshooting

### Script Won't Run
- Ensure you're running as Administrator
- Check PowerShell execution policy: `Set-ExecutionPolicy RemoteSigned`
- Verify PowerShell version: `$PSVersionTable.PSVersion`

### PHP Not Detected
- Install PHP in a standard location
- Ensure `php-cgi.exe` exists
- Manually configure PHP path if needed

### ASP.NET Issues
- Verify .NET Framework installation
- Check Windows Features for ASP.NET components
- Run `aspnet_regiis -i` manually if needed

## Advanced Configuration

For advanced users, the script can be modified to:
- Add custom PHP installation paths
- Configure additional application pools
- Set custom IIS features
- Add site-specific configurations

## Security Considerations

- Script requires administrator privileges
- Only enables necessary IIS features
- Does not modify security settings
- Logs all actions for audit purposes

## Support

For issues or questions:
1. Check the generated log file
2. Run with `-Verbose` for detailed output
3. Use `-WhatIf` to preview changes
4. Review IIS Event Logs for additional information

---

**Note**: This script is designed to fix common IIS issues automatically. For complex enterprise environments, additional customization may be required.