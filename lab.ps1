<#
firewall-docker-lab, for Windows PowerShell 5.1 and PowerShell 7.

  .\lab.ps1 up        build and start the lab, and wait for the FortiGate
  .\lab.ps1 down      stop and remove the containers; the FortiGate keeps its disk
  .\lab.ps1 clean     remove everything the lab created, the FortiGate's disk included
  .\lab.ps1 status    show the containers
  .\lab.ps1 test      run the feature checks from the desktop
  .\lab.ps1 logs      follow the FortiGate's console output
  .\lab.ps1 console   attach to the FortiGate's serial console (Ctrl-] leaves)

Uses Docker Desktop when "docker" works here. Otherwise it runs lab.sh in WSL, for Docker
installed inside WSL.
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive output')]
param([Parameter(Position = 0)][string]$Command = 'help')

Set-Location -LiteralPath $PSScriptRoot
$Project = 'firewall-docker-lab'
$Commands = 'up', 'down', 'clean', 'status', 'test', 'logs', 'console'

function Show-Usage([int]$Code) {
    Get-Content -LiteralPath $PSCommandPath -TotalCount 10 | Select-Object -Skip 3
    exit $Code
}

function Exit-WithError([string]$Message) {
    Write-Host "Error: $Message" -ForegroundColor Red
    exit 1
}

# True when a command line succeeds; its output is discarded
function Test-Quietly([string]$CommandLine) {
    cmd.exe /c "$CommandLine >nul 2>&1"
    return ($LASTEXITCODE -eq 0)
}

# A value from .env
function Get-Setting([string]$Name) {
    if (-not (Test-Path -LiteralPath .env)) { return '' }
    $line = Get-Content -LiteralPath .env | Where-Object { $_ -match "^$Name=" } | Select-Object -Last 1
    if ($line) { return $line.Substring($Name.Length + 1).Trim() }
    return ''
}

function Get-RandomPassword([int]$Length) {
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'.ToCharArray()
    $bytes = New-Object byte[] $Length
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    return -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
}

# Creates .env from .env.example, and generates any empty password
function Initialize-Env {
    if (-not (Test-Path -LiteralPath .env)) {
        Copy-Item -LiteralPath .env.example -Destination .env
        Write-Host 'Created .env'
    }
    $lines = @(Get-Content -LiteralPath .env)
    $changed = $false
    foreach ($entry in @(@('FGT_ADMIN_PASSWORD', 16), @('DESKTOP_PASSWORD', 8))) {
        $name = $entry[0]
        if (Get-Setting $name) { continue }
        $value = Get-RandomPassword $entry[1]
        $index = -1
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match "^$name=") { $index = $i; break }
        }
        if ($index -ge 0) { $lines[$index] = "$name=$value" } else { $lines += "$name=$value" }
        $changed = $true
        Write-Host "Generated $name in .env"
    }
    if ($changed) {
        # LF and no byte order mark, so WSL and Compose read it the same way
        [IO.File]::WriteAllText((Join-Path $PSScriptRoot '.env'), (($lines -join "`n") + "`n"))
    }
}

function Test-Image {
    $dir = Get-Setting 'FGT_IMAGE_DIR'
    if (-not $dir) { $dir = './images' }
    # Already extracted onto the FortiGate's disk
    if (Test-Quietly "docker volume inspect ${Project}_fortigate-disk") { return }
    $found = @(Get-ChildItem -Path $dir -Filter 'FGT_VM64_KVM*.zip' -ErrorAction SilentlyContinue) +
             @(Get-ChildItem -Path $dir -Filter '*.qcow2' -ErrorAction SilentlyContinue)
    if ($found.Count -eq 0) {
        Exit-WithError "No FortiGate image in ${dir}: download FGT_VM64_KVM-v7.2.0.F-build1157-FORTINET.out.kvm.zip into it (see README.md)"
    }
}

# Builds the images under the names Compose gives them. The builds use the host's network, so a VPN
# with a small MTU cannot stall the downloads; "docker compose build" has no way to allow that.
function Build-LabImage {
    foreach ($service in 'fortigate', 'desktop', 'testsite') {
        docker build --network host --tag "$Project-$service" "./$service"
        if ($LASTEXITCODE -ne 0) { Exit-WithError 'The build failed' }
    }
}

function Show-Summary {
    Write-Host ''
    Write-Host ("FortiGate GUI   http://localhost:{0}    admin / {1}" -f (Get-Setting 'FGT_GUI_PORT'), (Get-Setting 'FGT_ADMIN_PASSWORD'))
    Write-Host ("FortiGate SSH   ssh -p {0} admin@localhost" -f (Get-Setting 'FGT_SSH_PORT'))
    Write-Host ("Desktop         http://localhost:{0}    password {1}" -f (Get-Setting 'DESKTOP_PORT'), (Get-Setting 'DESKTOP_PASSWORD'))
    Write-Host 'Checks          .\lab.ps1 test'
}

if ($Commands -notcontains $Command) {
    if ('help', '-h', '--help', '/?' -contains $Command) { Show-Usage 0 }
    Show-Usage 1
}

# Docker Desktop, or else Docker inside WSL
if (-not (Get-Command docker -ErrorAction SilentlyContinue) -or -not (Test-Quietly 'docker info')) {
    if ((Get-Command wsl.exe -ErrorAction SilentlyContinue) -and (Test-Quietly 'wsl.exe -e docker info')) {
        & wsl.exe --cd $PSScriptRoot -e bash ./lab.sh $Command
        exit $LASTEXITCODE
    }
    Exit-WithError 'Docker is not running: start Docker Desktop, or install Docker in WSL (see README.md)'
}
if (-not (Test-Quietly 'docker compose version')) { Exit-WithError "Docker Compose v2 ('docker compose') is missing" }

switch ($Command) {
    'up' {
        Initialize-Env
        Test-Image
        Build-LabImage
        if (-not (Test-Quietly "docker run --rm --device /dev/kvm --entrypoint test $Project-fortigate -c /dev/kvm")) {
            Exit-WithError "Docker cannot use KVM (/dev/kvm). See 'Requirements' in README.md."
        }
        Write-Host "Starting. The FortiGate's first start takes a few minutes: '.\lab.ps1 logs' shows it booting."
        docker compose up -d --wait --wait-timeout 900
        if ($LASTEXITCODE -ne 0) { Exit-WithError "The lab did not come up: '.\lab.ps1 logs' shows why" }
        Show-Summary
    }
    'down' { docker compose down }
    'clean' {
        docker compose down --volumes --rmi all --remove-orphans
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Removed the lab's containers, networks, images and the FortiGate's disk. .env is kept."
        }
    }
    'status' { docker compose ps }
    'test' { docker compose exec -T desktop lab-check }
    'logs' { docker compose logs -f fortigate }
    'console' { docker compose exec fortigate console }
}
exit $LASTEXITCODE
