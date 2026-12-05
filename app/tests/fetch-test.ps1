# Offline tests of fetch.ps1, the Windows half of the minion-app launcher.
# Run on Windows with the Windows PowerShell 5.1 that comes with Windows:
#   powershell -NoProfile -ExecutionPolicy Bypass -File app\tests\fetch-test.ps1
# Invoke-WebRequest is replaced by a function of this session (a function
# wins over a cmdlet of the same name), which serves fixture archives and
# never the network.
$ErrorActionPreference = 'Stop'
$app = Split-Path -Parent $PSScriptRoot
$work = Join-Path ([IO.Path]::GetTempPath()) ('minion-app-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$script:pass = 0
$script:fail = 0
function Check([string]$Name, [bool]$Cond) {
    if ($Cond) { $script:pass++; Write-Output "ok   $Name" } else { $script:fail++; Write-Output "FAIL $Name" }
}

# Fixtures: minion_<v>_windows_<arch>_preview.zip holding minion.exe and LICENSE.
$fix = Join-Path $work 'fixtures'
New-Item -ItemType Directory -Path $fix | Out-Null
foreach ($v in '9.8.7', '9.8.8') {
    foreach ($a in 'amd64', 'arm64') {
        $src = Join-Path $work "src-$v-$a"
        New-Item -ItemType Directory -Path $src | Out-Null
        Set-Content -LiteralPath (Join-Path $src 'minion.exe') -Value "program $v $a"
        Set-Content -LiteralPath (Join-Path $src 'LICENSE') -Value 'license'
        Compress-Archive -Path (Join-Path $src '*') -DestinationPath (Join-Path $fix "minion_${v}_windows_${a}_preview.zip")
    }
}
function Pins([string]$Version) {
    Get-ChildItem -LiteralPath $fix -Filter "minion_${Version}_*" | ForEach-Object {
        (Get-FileHash -Algorithm SHA256 -LiteralPath $_.FullName).Hash.ToLowerInvariant() + '  ' + $_.Name
    }
}

$global:calls = New-Object System.Collections.ArrayList
$global:offline = $false
function global:Invoke-WebRequest {
    param([string]$Uri, [string]$OutFile, [switch]$UseBasicParsing)
    [void]$global:calls.Add($Uri)
    if ($global:offline) { throw 'no network' }
    if (-not $Uri.StartsWith('https://github.com/patrick-1984/ai-minion/releases/download/')) { throw "unexpected URL $Uri" }
    Copy-Item -LiteralPath (Join-Path $fix ($Uri -split '/')[-1]) -Destination $OutFile
}

# A copy of the bundle's fetch.ps1 with these pins.
function Bundle([string]$Version, [string[]]$Lines) {
    $b = Join-Path $work "bundle-$Version-$([guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory -Path $b | Out-Null
    Copy-Item -LiteralPath (Join-Path $app 'bundle\server\fetch.ps1') -Destination $b
    Set-Content -LiteralPath (Join-Path $b 'VERSION') -Value $Version
    if ($Lines) { Set-Content -LiteralPath (Join-Path $b 'checksums.txt') -Value $Lines } else { Set-Content -LiteralPath (Join-Path $b 'checksums.txt') -Value '' }
    return $b
}
$state = Join-Path $work 'home\.minion-claude-app'
function Fetch([string]$Bundle, [string]$Arch = 'AMD64') {
    $env:MINION_STATE_DIR = $state
    $env:PROCESSOR_ARCHITECTURE = $Arch
    $env:PROCESSOR_ARCHITEW6432 = ''
    $out = & (Join-Path $Bundle 'fetch.ps1') 2>$null
    return @{ Out = $out; Code = $LASTEXITCODE }
}
$exe = Join-Path $state 'program\9.8.7\minion.exe'

try {
    $b = Bundle '9.8.7' (Pins '9.8.7')
    $r = Fetch $b
    Check 'first start prints the program path' ($r.Code -eq 0 -and $r.Out -eq $exe)
    Check 'first start downloaded the pinned asset once' ($global:calls.Count -eq 1 -and $global:calls[0] -eq 'https://github.com/patrick-1984/ai-minion/releases/download/v9.8.7/minion_9.8.7_windows_amd64_preview.zip')
    Check 'the program is cached' ((Get-Content -LiteralPath $exe) -eq 'program 9.8.7 amd64')
    Check 'no download left behind' (@(Get-ChildItem -LiteralPath (Join-Path $state 'program') -Force | Where-Object { $_.Name -ne '9.8.7' }).Count -eq 0)

    $global:offline = $true
    $r = Fetch $b
    Check 'offline start uses the cache' ($r.Code -eq 0 -and $r.Out -eq $exe -and $global:calls.Count -eq 1)

    Remove-Item -LiteralPath $state -Recurse -Force
    $r = Fetch $b
    Check 'first start without network fails' ($r.Code -ne 0 -and -not $r.Out -and -not (Test-Path -LiteralPath $exe))
    $global:offline = $false

    Remove-Item -LiteralPath $state -Recurse -Force -ErrorAction SilentlyContinue
    $wrong = Pins '9.8.7' | ForEach-Object { if ($_ -match 'amd64') { ('0' * 64) + '  ' + ($_ -split '\s+')[1] } else { $_ } }
    $r = Fetch (Bundle '9.8.7' $wrong)
    Check 'a wrong checksum is refused' ($r.Code -ne 0 -and -not $r.Out)
    Check 'nothing cached after a wrong checksum' (-not (Test-Path -LiteralPath (Join-Path $state 'program\9.8.7')) -and @(Get-ChildItem -LiteralPath (Join-Path $state 'program') -Force).Count -eq 0)

    $other = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $fix 'minion_9.8.8_windows_amd64_preview.zip')).Hash.ToLowerInvariant()
    $r = Fetch (Bundle '9.8.7' @("$other  minion_9.8.7_windows_amd64_preview.zip"))
    Check 'another file under the pinned name is refused' ($r.Code -ne 0 -and -not (Test-Path -LiteralPath $exe))

    $n = $global:calls.Count
    $r = Fetch (Bundle '9.8.7' @(Pins '9.8.7' | Where-Object { $_ -notmatch 'amd64' }))
    Check 'an asset missing from checksums.txt is refused without a download' ($r.Code -ne 0 -and $global:calls.Count -eq $n)
    $r = Fetch (Bundle '9.8.7' @())
    Check 'an empty checksums.txt is refused' ($r.Code -ne 0)
    $r = Fetch (Bundle '9.8.7' @((Pins '9.8.7') + (Pins '9.8.7')))
    Check 'a duplicated line is refused' ($r.Code -ne 0)

    $r = Fetch (Bundle '9.8.7' (Pins '9.8.7')) 'ARM64'
    Check 'Windows on Arm gets the arm64 archive' ($r.Code -eq 0 -and $global:calls[-1] -match 'minion_9.8.7_windows_arm64_preview.zip' -and (Get-Content -LiteralPath $r.Out) -eq 'program 9.8.7 arm64')
    $r = Fetch (Bundle '9.8.8' (Pins '9.8.8'))
    Check 'a new version downloads its program' ($r.Code -eq 0 -and $r.Out -eq (Join-Path $state 'program\9.8.8\minion.exe'))
    Check 'the old version is removed' (-not (Test-Path -LiteralPath (Join-Path $state 'program\9.8.7')))
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Output ''
Write-Output "passed $script:pass, failed $script:fail"
if ($script:fail -ne 0) { exit 1 }
