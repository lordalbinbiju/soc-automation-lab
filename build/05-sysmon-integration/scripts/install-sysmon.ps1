# ============================================================
#       ____                           ____         __       ____       
#      / __/_ _____ __ _  ___  ___    /  _/__  ___ / /____ _/ / /__ ____
#     _\ \/ // (_-</  ' \/ _ \/ _ \  _/ // _ \(_-</ __/ _ `/ / / -_) __/
#    /___/\_, /___/_/_/_/\___/_//_/ /___/_//_/___/\__/\_,_/_/_/\__/_/   
#        /___/                                                          
#  SOC Automation Lab | Windows Endpoint
#
#  Downloads Sysmon from Microsoft Sysinternals
#  Downloads the Balanced configuration from sysmon-modular
#  Installs or updates Sysmon using the downloaded configuration
# ============================================================

$ErrorActionPreference = "Stop"

# -------------------- CONFIGURATION --------------------------

$InstallDir = "C:\Tools\Sysmon"
$SysmonZip  = Join-Path $InstallDir "Sysmon.zip"
$ConfigFile = Join-Path $InstallDir "sysmonconfig.xml"

$SysmonUrl = "https://download.sysinternals.com/files/Sysmon.zip"

$ConfigUrl = "https://github.com/olafhartong/sysmon-modular/releases/latest/download/sysmonconfig.xml"

# -------------------- DISPLAY HELPERS ------------------------

function Show-Banner {
    Clear-Host
    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "              SYSMON INSTALLATION WIZARD" -ForegroundColor Cyan
    Write-Host "                 SOC AUTOMATION LAB" -ForegroundColor DarkCyan
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
}

function Show-Step {
    param([string]$Message)

    Write-Host ""
    Write-Host "[*] $Message" -ForegroundColor Cyan
}

function Show-Success {
    param([string]$Message)

    Write-Host "[+] $Message" -ForegroundColor Green
}

function Show-Warning {
    param([string]$Message)

    Write-Host "[!] $Message" -ForegroundColor Yellow
}

# -------------------- ADMINISTRATOR CHECK -------------------

$Identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$Principal = New-Object Security.Principal.WindowsPrincipal($Identity)

if (-not $Principal.IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)) {
    Write-Host ""
    Write-Host "Administrator privileges are required." -ForegroundColor Red
    Write-Host "Close this window and reopen PowerShell using Run as administrator."
    exit 1
}

# -------------------- DOWNLOAD FUNCTION ---------------------

function Download-File {
    param(
        [string]$Url,
        [string]$Destination,
        [string]$Description
    )

    Write-Host ""
    Write-Host "Downloading $Description..." -ForegroundColor Cyan

    # HttpClient allows us to display a percentage-based progress bar.
    Add-Type -AssemblyName System.Net.Http

    $Client = New-Object System.Net.Http.HttpClient
    $Response = $null
    $InputStream = $null
    $OutputStream = $null

    try {
        $Response = $Client.GetAsync(
            $Url,
            [System.Net.Http.HttpCompletionOption]::ResponseHeadersRead
        ).GetAwaiter().GetResult()

        $Response.EnsureSuccessStatusCode()

        $TotalBytes = $Response.Content.Headers.ContentLength
        $InputStream = $Response.Content.ReadAsStreamAsync().GetAwaiter().GetResult()

        $OutputStream = [System.IO.File]::Create($Destination)

        $Buffer = New-Object byte[] 81920
        $DownloadedBytes = 0

        while (($Read = $InputStream.Read($Buffer, 0, $Buffer.Length)) -gt 0) {
            $OutputStream.Write($Buffer, 0, $Read)
            $DownloadedBytes += $Read

            if ($TotalBytes -gt 0) {
                $Percent = [math]::Min(
                    100,
                    [math]::Round(($DownloadedBytes / $TotalBytes) * 100)
                )

                Write-Progress `
                    -Activity "Downloading $Description" `
                    -Status "$Percent% complete" `
                    -PercentComplete $Percent
            }
            else {
                Write-Progress `
                    -Activity "Downloading $Description" `
                    -Status "$([math]::Round($DownloadedBytes / 1MB, 2)) MB downloaded" `
                    -PercentComplete 0
            }
        }

        Write-Progress -Activity "Downloading $Description" -Completed

        Show-Success "$Description downloaded successfully."
    }
    finally {
        if ($OutputStream) { $OutputStream.Dispose() }
        if ($InputStream) { $InputStream.Dispose() }
        if ($Response) { $Response.Dispose() }
        if ($Client) { $Client.Dispose() }
    }
}

# -------------------- MAIN INSTALLATION ---------------------

try {
    Show-Banner

    Write-Host "This wizard will install Sysmon and configure it for endpoint monitoring."
    Write-Host "Installation directory: $InstallDir"
    Write-Host ""

    $Confirmation = Read-Host "Continue with installation? (Y/N)"

    if ($Confirmation -notmatch '^(Y|YES)$') {
        Write-Host "Installation cancelled." -ForegroundColor Yellow
        exit 0
    }

    # Create installation directory.
    Show-Step "Preparing installation directory"

    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null

    Show-Success "Installation directory is ready."

    # Download Sysmon.
    Show-Step "Downloading Microsoft Sysmon"

    Download-File `
        -Url $SysmonUrl `
        -Destination $SysmonZip `
        -Description "Microsoft Sysmon"

    # Extract Sysmon.
    Show-Step "Extracting Sysmon archive"

    Expand-Archive `
        -Path $SysmonZip `
        -DestinationPath $InstallDir `
        -Force

    Show-Success "Sysmon archive extracted."

    # Select the executable based on OS architecture.
    $Architecture = $env:PROCESSOR_ARCHITECTURE

    if ($Architecture -eq "ARM64") {
        $SysmonExe = Join-Path $InstallDir "Sysmon64a.exe"
    }
    elseif ([Environment]::Is64BitOperatingSystem) {
        $SysmonExe = Join-Path $InstallDir "Sysmon64.exe"
    }
    else {
        $SysmonExe = Join-Path $InstallDir "Sysmon.exe"
    }

    if (-not (Test-Path $SysmonExe)) {
        throw "Could not locate the appropriate Sysmon executable: $SysmonExe"
    }

    Show-Success "Detected architecture: $Architecture"

    # Download the Sysmon Modular Balanced configuration.
    Show-Step "Downloading Sysmon Modular configuration"

    Download-File `
        -Url $ConfigUrl `
        -Destination $ConfigFile `
        -Description "Sysmon Modular Balanced configuration"

    # Validate that the downloaded file is valid XML.
    Show-Step "Validating configuration file"

    try {
        [xml]$ConfigXml = Get-Content -Path $ConfigFile -Raw
    }
    catch {
        throw "The downloaded configuration is not valid XML."
    }

    if ($ConfigXml.DocumentElement.LocalName -ne "Sysmon") {
        throw "The downloaded XML does not appear to be a Sysmon configuration."
    }

    Show-Success "Configuration XML validation passed."

    # Check whether Sysmon is already installed.
    Show-Step "Checking existing Sysmon installation"

    $ExistingService = Get-Service -Name "Sysmon64", "Sysmon" `
        -ErrorAction SilentlyContinue |
        Select-Object -First 1

    if ($ExistingService) {
        Show-Warning "An existing Sysmon service was detected."

        $Choice = Read-Host "Update its configuration using this file? (Y/N)"

        if ($Choice -notmatch '^(Y|YES)$') {
            Write-Host "Configuration update skipped." -ForegroundColor Yellow
            exit 0
        }

        Show-Step "Updating existing Sysmon configuration"

        & $SysmonExe -c $ConfigFile

        if ($LASTEXITCODE -ne 0) {
            throw "Sysmon configuration update failed with exit code $LASTEXITCODE."
        }
    }
    else {
        # Install Sysmon and accept the Sysinternals EULA.
        Show-Step "Installing Sysmon with the selected configuration"

        & $SysmonExe -accepteula -i $ConfigFile

        if ($LASTEXITCODE -ne 0) {
            throw "Sysmon installation failed with exit code $LASTEXITCODE."
        }
    }

    # Verify that Sysmon is installed and running.
    Show-Step "Verifying Sysmon service"

    Start-Sleep -Seconds 3

    $SysmonService = Get-Service -Name "Sysmon64", "Sysmon" `
        -ErrorAction SilentlyContinue |
        Select-Object -First 1

    if (-not $SysmonService) {
        throw "Sysmon service was not found after installation."
    }

    if ($SysmonService.Status -ne "Running") {
        throw "Sysmon service exists but is not running. Current state: $($SysmonService.Status)"
    }

    # Check that the Sysmon event log exists.
    $EventLog = Get-WinEvent -ListLog "Microsoft-Windows-Sysmon/Operational" `
        -ErrorAction SilentlyContinue

    if (-not $EventLog) {
        Show-Warning "Sysmon service is running, but its Operational event log was not found."
    }
    else {
        Show-Success "Sysmon Operational event log is available."
    }

    # -------------------- COMPLETION -------------------------

    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host "                 INSTALLATION COMPLETE" -ForegroundColor Green
    Write-Host "============================================================" -ForegroundColor Green

    Write-Host ""
    Write-Host "Sysmon Service : $($SysmonService.Name)"
    Write-Host "Service Status : $($SysmonService.Status)"
    Write-Host "Executable     : $SysmonExe"
    Write-Host "Configuration  : $ConfigFile"
    Write-Host ""

    Show-Success "Your Windows endpoint is now running Sysmon."
    Write-Host "Next step: Configure the Wazuh Agent to collect Sysmon events."
    Write-Host ""

}
catch {
    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Red
    Write-Host "                  INSTALLATION FAILED" -ForegroundColor Red
    Write-Host "============================================================" -ForegroundColor Red

    Write-Host ""
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Review the error and run the script again."
    exit 1
}
