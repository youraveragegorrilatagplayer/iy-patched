# Scans Infinite Yield plugins and writes a report of likely-broken ones.
# Read-only: it never moves or changes plugin files.
param(
    [string]$Workspace = "$env:LOCALAPPDATA\Potassium\workspace",
    [string]$Report    = "$PSScriptRoot\plugin-report.csv"
)

# Code patterns that no longer work in current Roblox, or only worked on dead executors.
$dead = [ordered]@{
    'waits for CoreGui TopBar (gone, hangs forever)' = 'WaitForChild\(\s*["'']TopBar["'']\s*\)|RobloxGui\.TopBar'
    'legacy chat API (removed by Roblox)'            = 'SayMessageRequest|DefaultChatSystemChatEvents|OnMessageDoneFiltering|PlayerGui\.Chat\b|ChatService\b.*GetSpeaker'
    'Synapse-only API (executor is dead)'            = '\bsyn\.(request|protect_gui|crypt|queue_on_teleport|write_clipboard|secure_call)|syn_checkcaller|is_synapse_function'
    'other dead executor checks'                     = 'KRNL_LOADED|is_sirhurt_closure|pebc_execute|PROTOSMASHER_LOADED|is_protosmasher|SENTINEL_LOADED|issentinelclosure|fluxus\.'
    'loads code from Pastebin/old hosts'             = 'HttpGet(Async)?\(\s*["'']https?://(pastebin\.com|hastebin\.com|ghostbin|paste\.ee|rentry\.co)'
}
# These only mean "some features probably don't work", not "remove it".
$warnOnly = @(
    'loads code from Pastebin/old hosts'
    'legacy chat API (removed by Roblox)'
    'Synapse-only API (executor is dead)'
    'other dead executor checks'
)
# Things worth reading before you trust a plugin.
$suspicious = [ordered]@{
    'sends data to a Discord webhook'                = 'discord(app)?\.com/api/webhooks'
    'looks up your IP address'                       = 'ipify|ip-api\.com|ipinfo\.io|api\.myip|icanhazip'
    'hooks every game call (__namecall/__index)'     = 'hookmetamethod|__namecall\s*=|__index\s*=\s*newcclosure'
    'overwrites or deletes .iy/.lua/.txt files'      ='delfile\(|delfolder\(|writefile\(\s*["''][^"'']*\.(lua|txt|iy)["'']'
}

$cfgPath = Join-Path $Workspace "IY_FE.iy"
$loaded = @()
if (Test-Path $cfgPath) {
    try { $loaded = (Get-Content $cfgPath -Raw | ConvertFrom-Json).PluginsTable } catch { Write-Warning "Could not read IY_FE.iy: $_" }
}

$files  = Get-ChildItem $Workspace -File -Filter *.iy | Where-Object { $_.Name -ne "IY_FE.iy" }
$hashes = @{}
$rows   = foreach ($f in $files) {
    $text = [IO.File]::ReadAllText($f.FullName)
    $hash = (Get-FileHash $f.FullName -Algorithm SHA1).Hash
    $problems = New-Object System.Collections.Generic.List[string]
    $warnings = New-Object System.Collections.Generic.List[string]

    if ($loaded -and ($loaded -notcontains $f.Name)) { $problems.Add('IY failed to load it (removed from IY_FE.iy)') }
    if ($f.Length -lt 150) { $warnings.Add("tiny file ($($f.Length) bytes)") }
    # Plugins use either a raw Commands table or the PluginAPI helper (return Plugin.PluginTable).
    $looksValid = ($text -match '\[?["'']?Commands["'']?\]?\s*=') -or ($text -match 'PluginAPI|PluginTable')
    $inConfig   = $loaded -contains $f.Name
    if (-not $looksValid -and -not $inConfig) { $problems.Add('not a recognizable IY plugin') }
    elseif (-not $looksValid) { $warnings.Add('unusual format (may be obfuscated)') }

    foreach ($k in $dead.Keys) {
        if ($text -match $dead[$k]) {
            if ($warnOnly -contains $k) { $warnings.Add($k) } else { $problems.Add($k) }
        }
    }
    $flags = New-Object System.Collections.Generic.List[string]
    foreach ($k in $suspicious.Keys) { if ($text -match $suspicious[$k]) { $flags.Add($k) } }

    if ($hashes.ContainsKey($hash)) { $problems.Add("exact duplicate of $($hashes[$hash])") }
    else { $hashes[$hash] = $f.Name }

    $verdict = if ($problems.Count) { 'BROKEN' } elseif ($flags.Count) { 'SUSPICIOUS' } elseif ($warnings.Count) { 'CHECK' } else { 'OK' }
    [pscustomobject]@{
        Verdict    = $verdict
        Name       = $f.Name
        Bytes      = $f.Length
        Problems   = ($problems -join '; ')
        Suspicious = ($flags -join '; ')
        Warnings   = ($warnings -join '; ')
    }
}

$rows | Sort-Object Verdict, Name | Export-Csv $Report -NoTypeInformation -Encoding UTF8
$rows | Group-Object Verdict | ForEach-Object { "{0,-7} {1}" -f $_.Name, $_.Count }
"Report: $Report"
