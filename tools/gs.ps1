param([switch]$Indice, [string[]]$Nombre, [switch]$Pull)
$dir = Join-Path $PSScriptRoot 'apps_script'
if ($Pull) { Push-Location $dir; clasp pull; Pop-Location; return }
$files = Get-ChildItem $dir -Filter *.js
function Tapar($t) { [regex]::Replace($t, 'AIza[0-9A-Za-z_-]{35}', '<API_KEY_OCULTA>') }
if ($Indice) {
  $out = foreach ($f in $files) {
    $i = 0
    foreach ($l in (Get-Content $f.FullName -Encoding UTF8)) {
      $i++
      if ($l -match '^\s*function\s+(\w+)') { '{0}:{1} {2}' -f $f.Name, $i, $Matches[1] }
      elseif ($l -match '^(var|const|let)\s+(\w+)\s*=') { '{0}:{1} [{2}] {3}' -f $f.Name, $i, $Matches[1], $Matches[2] }
    }
  }
  Set-Clipboard -Value (Tapar ($out -join "`r`n"))
  Write-Host "Indice copiado al portapapeles ($($out.Count) lineas)"
  return
}
if (-not $Nombre) { Write-Host 'Usa -Indice, -Nombre f1,f2 o -Pull'; return }
$res = foreach ($n in $Nombre) {
  $hit = $null
  foreach ($f in $files) {
    $lines = Get-Content $f.FullName -Encoding UTF8
    for ($i = 0; $i -lt $lines.Count; $i++) {
      if ($lines[$i] -match ('^\s*function\s+' + [regex]::Escape($n) + '\s*\(')) { $hit = @($f, $lines, $i); break }
    }
    if ($hit) { break }
  }
  if (-not $hit) { "// NO ENCONTRADA: $n"; continue }
  $f = $hit[0]; $lines = $hit[1]; $start = $hit[2]
  $depth = 0; $seen = $false; $end = $lines.Count - 1
  for ($j = $start; $j -lt $lines.Count; $j++) {
    $s = $lines[$j] -replace "'(?:[^'\\]|\\.)*'", '' -replace '"(?:[^"\\]|\\.)*"', '' -replace '//.*$', ''
    foreach ($c in $s.ToCharArray()) {
      if ($c -eq '{') { $depth++; $seen = $true } elseif ($c -eq '}') { $depth-- }
    }
    if ($seen -and $depth -le 0) { $end = $j; break }
  }
  "// ===== $($f.Name) lineas $($start + 1)-$($end + 1) ====="
  ($lines[$start..$end] -join "`r`n")
}
$txt = Tapar ($res -join "`r`n`r`n")
Set-Clipboard -Value $txt
Write-Host "Copiado al portapapeles ($([math]::Round($txt.Length / 1KB, 1)) KB)"