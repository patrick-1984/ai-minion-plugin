# Part of the Windows launcher of the Minion app plugin (launch.cmd), for the
# Windows PowerShell 5.1 that comes with Windows.
#
# Makes sure the program of the pinned Minion version (VERSION) is in the state
# folder of this Claude app installation (MINION_STATE_DIR, set by launch.cmd)
# and prints its path (launch.cmd discards it and builds the same path itself,
# so that no path passes through the console code page). A missing program is
# downloaded once over HTTPS and accepted only when its SHA-256 equals the line
# of the pinned checksums.txt (the release's signed list, copied into the
# plugin); later starts need no network, and every start checks the kept
# program against that pin. Messages go to stderr (the app's log).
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

    $asset = "minion_${version}_windows_${arch}_preview.zip"
    $want = @(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'checksums.txt') | ForEach-Object {
            $f = $_.Trim() -split '\s+'
            if ($f.Count -eq 2 -and ($f[1] -ceq $asset -or $f[1] -ceq "*$asset")) { $f[0] }
        })
    if ($want.Count -ne 1 -or $want[0] -cnotmatch '^[0-9a-f]{64}$') {
        Fail "the pinned checksums.txt (Minion $version) has no single line for $asset"
    }

    # One folder per version and processor, in programs\, which no launcher
    # cleans up: a program is never deleted while another launcher may start
    # it. (Launchers before 0.33.2 used program\ and remove its older folders.)
    # launch.cmd builds the same path.
    $programs = Join-Path $state 'programs'
    $dir = Join-Path $programs "$version-$arch"
    $exe = Join-Path $dir 'minion.exe'
    $sum = Join-Path $dir 'minion.sum'
    # The program in $dir was unpacked from the pinned archive and is unchanged
    # since: minion.sum holds "<archive SHA-256> <program SHA-256>", written
    # after a verified download. A damaged program, or one made for another
    # pin, does not match and is downloaded again.
    function Test-Program {
        if (-not (Test-Path -LiteralPath $exe -PathType Leaf) -or -not (Test-Path -LiteralPath $sum -PathType Leaf)) { return $false }
        $line = ([IO.File]::ReadAllText($sum)).Trim()
        $got = (Get-FileHash -Algorithm SHA256 -LiteralPath $exe).Hash.ToLowerInvariant()
        return ($line -ceq "$($want[0]) $got")
    }
    if (Test-Program) {
        Write-Output $exe
        exit 0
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
        $newSum = Join-Path $out 'minion.sum'
        [IO.File]::WriteAllText($newSum, "$($want[0]) $((Get-FileHash -Algorithm SHA256 -LiteralPath $new).Hash.ToLowerInvariant())")
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        # Launchers publish one at a time (an exclusive lock file), so none sees
        # a program without its record and moves aside one that another has
        # just checked. A launcher that was faster may have put the program
        # there meanwhile: a valid one stays. Otherwise an invalid program is
        # moved aside (a running one can be renamed, not replaced) and the new
        # one moved in, then its record.
        $lock = $null
        for ($i = 0; $i -lt 600 -and -not $lock; $i++) {
            try { $lock = [IO.File]::Open((Join-Path $dir 'minion.lock'), 'OpenOrCreate', 'ReadWrite', 'None') } catch { Start-Sleep -Milliseconds 100 }
        }
        if (-not $lock) { Fail "another start of the Minion app plugin keeps $dir locked" }
        try {
            if (-not (Test-Program)) {
                if (Test-Path -LiteralPath $exe) { [IO.File]::Move($exe, "$exe.old-" + [guid]::NewGuid().ToString('N')) }
                [IO.File]::Move($new, $exe)
                [IO.File]::Copy($newSum, $sum, $true)
            }
        } finally {
            $lock.Dispose()
        }
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }

    if (-not (Test-Program)) { Fail "the program in $dir does not match its pinned checksum after the download" }
    # Programs moved aside: removed once no process runs them any more.
    Get-ChildItem -LiteralPath $dir -Filter 'minion.exe.old-*' -File |
        ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue }
    Write-Output $exe
    exit 0
} catch {
    Fail $_.Exception.Message
}
