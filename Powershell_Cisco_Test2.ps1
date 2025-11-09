<#
.SYNOPSIS
    Send a Cisco configuration file on serial port (COM3)
#>


[string]$ConfigFile = ".\Config-C180X.txt"                                             # Configuration file for hardware
[string]$COM = "COM3"                                                                  # Port COM used
[int]$BaudRate = 9600                                                                  # Bauds rate
[int]$Timeout = 2000                                                                   # Time in ms for wait prompt

if (!(Test-Path $ConfigFile)) {                                                        # config file exist ?
    Write-Host "Filename $ConfigFile is not found." -ForegroundColor Red               # no
    exit                                                                               # quit the script
}

# Create and open serial port                                          
$port = New-Object System.IO.Ports.SerialPort $COM, $BaudRate, "None", 8, "One"
$port.ReadTimeout = 2000                                                               # Timeout for read
$port.WriteTimeout = 2000                                                              # Timeout for write
$port.Open()                                                                           # Open port COM

$port.DiscardInBuffer()
$port.DiscardOutBuffer()

Write-Host "Serial port $COM ouvert at $BaudRate bauds."
Write-Host "Send configuration file $ConfigFile to cisco hardware..."
Write-Host "--------------------------------------------------------"

$port.WriteLine("`r")                                                                  # Send CR to have Cisco prompt

# Wait for cisco prompt
function Wait-CiscoPrompt($port, $timeout) {
    $buffer = ""
    $stopwatch = [Diagnostics.Stopwatch]::StartNew()
    while ($stopwatch.ElapsedMilliseconds -lt $timeout) {
        try { $buffer += $port.ReadExisting() } catch {}
        if ($buffer -match ".*[#>]") { return $true }
        Start-Sleep -Milliseconds 100
    }
    return $false
}


# Read all line from test file
$configLines = Get-Content -Path $ConfigFile

foreach ($line in $configLines) {                                                      # Send command line by line
    if ([string]::IsNullOrWhiteSpace($line)) { continue }                              # no empty line
    
    # Read initial prompt
    if (-not (Wait-CiscoPrompt $port $Timeout)) { }#throw "Prompt Cisco non détecté sur $com" }
    $prompt = $port.ReadExisting() -replace "`r|`n",""
    Write-Host "Prompt détecté : $prompt"
    Write-Host "Send command: $line"
    $port.WriteLine($line + "`r")                             
    Start-Sleep -Milliseconds 400
    try {
        $response = $port.ReadExisting()                                               # check return prompt
        if ($response) { Write-Host $response }
    } catch {}
}

# Fermeture propre du port
$port.Close()                                                                          # Close Port COM
$port.Dispose()                                                                        # release memory object
Write-Host "Port $COM is closed, end of configuration." -ForegroundColor Green
read-host                                                                              # wait for ENTER key