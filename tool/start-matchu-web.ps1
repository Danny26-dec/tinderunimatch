$ErrorActionPreference = 'Stop'
$matchuRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$matchuProbe = [Net.Sockets.TcpClient]::new()
$matchuPortBusy = $false
try { $matchuProbe.Connect('localhost', 5858); $matchuPortBusy = $true }
catch [Net.Sockets.SocketException] { }
finally { $matchuProbe.Dispose() }
if ($matchuPortBusy) {
  Write-Host 'El puerto 5858 ya esta en uso. No se inicia otro servidor.'
  Write-Host 'Comprueba la instancia existente en http://localhost:5858.'
  return
}
Push-Location -LiteralPath $matchuRoot
try {
  & flutter run -d chrome --release --no-web-resources-cdn --web-port 5858 --web-hostname localhost
}
finally { Pop-Location }
