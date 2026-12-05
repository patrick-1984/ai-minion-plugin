# Part of the Windows launcher of the Minion app plugin (launch.cmd), for the
# Windows PowerShell 5.1 that comes with Windows.
#
# Makes sure the program of the pinned Minion version (VERSION) is in the state
# folder of this Claude app installation (MINION_STATE_DIR, set by launch.cmd)
# and prints its path (launch.cmd discards it and builds the same path itself,
# so that no path passes through the console code page). A missing program is
# downloaded once over HTTPS and accepted only when its SHA-256 equals the line
# of the pinned checksums.txt (the release's signed list, copied into the
# plugin); later starts need no network. Messages go to stderr (the app's log).
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

function Fail([string]$Message) {
    [Console]::Error.WriteLine("minion-app: $Message")
    exit 1
}

try {
    $version = [string](Get-Content -LiteralPath (Join-Path $PSScriptRoot 'VERSION') -TotalCount 1)
    $version = $version.Trim()
    if ($version -notmatch '^[0-9A-Za-z.+-]+$') { Fail "the plugin's VERSION file is not usable" }
    $state = $env:MINION_STATE_DIR
    if (-not $state) { Fail 'MINION_STATE_DIR is not set' }
    $cpu = $env:PROCESSOR_ARCHITEW6432
    if (-not $cpu) { $cpu = $env:PROCESSOR_ARCHITECTURE }
    switch ($cpu) {
        'AMD64' { $arch = 'amd64' }
        'ARM64' { $arch = 'arm64' }
        default { Fail "unsupported processor $cpu" }
    }

    $programs = Join-Path $state 'program'
    $dir = Join-Path $programs $version
    $exe = Join-Path $dir 'minion.exe'
    if (Test-Path -LiteralPath $exe -PathType Leaf) {
        Write-Output $exe
        exit 0
    }

    $asset = "minion_${version}_windows_${arch}_preview.zip"
    $want = @(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'checksums.txt') | ForEach-Object {
            $f = $_.Trim() -split '\s+'
            if ($f.Count -eq 2 -and ($f[1] -ceq $asset -or $f[1] -ceq "*$asset")) { $f[0] }
        })
    if ($want.Count -ne 1 -or $want[0] -cnotmatch '^[0-9a-f]{64}$') {
        Fail "the pinned checksums.txt (Minion $version) has no single line for $asset"
    }

    New-Item -ItemType Directory -Force -Path $programs | Out-Null
    $tmp = Join-Path $programs ('.fetch-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        $zip = Join-Path $tmp $asset
        $url = "https://github.com/patrick-1984/ai-minion/releases/download/v$version/$asset"
        [Console]::Error.WriteLine("minion-app: downloading $url")
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        try {
            Invoke-WebRequest -UseBasicParsing -TimeoutSec 300 -Uri $url -OutFile $zip
        } catch {
            Fail "the download of $url failed (the first start needs the network): $($_.Exception.Message)"
        }
        $got = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash.ToLowerInvariant()
        if ($got -ne $want[0]) { Fail "$asset does not match the pinned checksum (got $got, want $($want[0])): refused" }
        $out = Join-Path $tmp 'out'
        Expand-Archive -LiteralPath $zip -DestinationPath $out
        $new = Join-Path $out 'minion.exe'
        if (-not (Test-Path -LiteralPath $new -PathType Leaf)) { Fail "$asset holds no minion.exe" }
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        # One move: the program is either complete or absent. A launcher that
        # was faster has put the same program there already.
        try { [IO.File]::Move($new, $exe) } catch { if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw } }
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }

    # Programs of other versions are no longer used. A folder written in the
    # last day may belong to a launcher of another plugin version starting
    # right now (an update), and a running program cannot be removed: both stay
    # until a later download. Hidden folders are downloads in progress.
    $cutoff = (Get-Date).AddDays(-1)
    Get-ChildItem -LiteralPath $programs -Directory |
        Where-Object { $_.Name -ne $version -and -not $_.Name.StartsWith('.') -and $_.LastWriteTime -lt $cutoff } |
        ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Output $exe
    exit 0
} catch {
    Fail $_.Exception.Message
}
