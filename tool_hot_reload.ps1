$pidTarget = 23756
$proc = Get-Process -Id $pidTarget -ErrorAction SilentlyContinue
if (-not $proc) {
  Write-Output 'FLUTTER_RUN_GONE'
  exit 1
}

# Prefer Flutter's compile+reload path via attach stdin.
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = 'flutter'
$psi.Arguments = 'attach -d RMX3760 --debug-url http://127.0.0.1:59995/KGN5-ToCJj0=/'
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.CreateNoWindow = $true
$p = [System.Diagnostics.Process]::Start($psi)

$deadline = [DateTime]::UtcNow.AddSeconds(45)
$attached = $false
while ([DateTime]::UtcNow -lt $deadline) {
  if ($p.HasExited) { break }
  $line = $p.StandardOutput.ReadLine()
  if ($null -eq $line) { Start-Sleep -Milliseconds 100; continue }
  Write-Output $line
  if ($line -match 'Flutter run key commands|Waiting for a connection|Successfully connected|A Dart VM Service') {
    $attached = $true
    break
  }
}

if (-not $attached) {
  # Still try sending reload in case attach prompt is ready without matching text yet.
  Start-Sleep -Seconds 2
}

$p.StandardInput.WriteLine('r')
$p.StandardInput.Flush()
Start-Sleep -Seconds 8

# Capture recent output
while (-not $p.StandardOutput.EndOfStream) {
  $more = $p.StandardOutput.ReadLine()
  if ($null -eq $more) { break }
  Write-Output $more
  if ($more -match 'Reloaded|Reload already in progress|Error|Failed') { break }
}

try { $p.StandardInput.WriteLine('q'); $p.StandardInput.Flush() } catch {}
Start-Sleep -Seconds 1
if (-not $p.HasExited) { $p.Kill() }
Write-Output 'HOT_RELOAD_ATTEMPTED'
