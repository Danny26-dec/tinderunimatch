$ErrorActionPreference = 'Stop'
$matchuRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$webPort = 64101
$proxyScript = Join-Path $matchuRoot 'tool\matchu-local-real-web.cjs'
$webOutput = Join-Path $matchuRoot 'build\web-matchu-real'
$nodeExe = (Get-Command node.exe -ErrorAction Stop).Source
$chromeExe = 'C:\Program Files\Google\Chrome\Application\chrome.exe'

if ($env:MATCHU_ENV -eq 'emulator' -or $env:FIREBASE_AUTH_EMULATOR_HOST -or $env:FIRESTORE_EMULATOR_HOST) {
  throw 'Cierra primero la configuración del emulador; no mezclaré emuladores con la build de producción local.'
}

foreach ($port in @($webPort)) {
  $probe = [Net.Sockets.TcpClient]::new()
  try {
    $probe.Connect('127.0.0.1', $port)
    throw "El puerto local $port ya está en uso; no iniciaré MatchU en otro servicio."
  }
  catch [Net.Sockets.SocketException] { }
  finally { $probe.Dispose() }
}

$health = Invoke-RestMethod -Uri 'https://tinderunimatch.onrender.com/healthz' -TimeoutSec 45
if ($health.status -ne 'ok' -or $health.project -ne 'base-af85d') {
  throw 'Render no confirmó el proyecto Firebase de producción esperado.'
}

Push-Location -LiteralPath $matchuRoot
try {
  & flutter build web --release --no-web-resources-cdn `
    --output $webOutput `
    '--dart-define=MATCHU_FIREBASE_EMULATORS=false' `
    '--dart-define=MATCHU_API=/api'
  if ($LASTEXITCODE -ne 0) { throw "Flutter Web terminó con código $LASTEXITCODE." }

  foreach ($relativePath in @(
    'index.html',
    'main.dart.js',
    'assets\AssetManifest.bin.json',
    'assets\FontManifest.json',
    'assets\assets\matchu-campus.png',
    'favicon.svg'
  )) {
    if (-not (Test-Path -LiteralPath (Join-Path $webOutput $relativePath) -PathType Leaf)) {
      throw "La build Flutter está incompleta; falta $relativePath. No iniciaré el servidor."
    }
  }
}
finally { Pop-Location }

$env:MATCHU_LOCAL_WEB_PORT = [string]$webPort
$env:MATCHU_LOCAL_WEB_ROOT = $webOutput
Write-Host "Producción comprobada: Firebase base-af85d y Render $($health.revision)."
Write-Host 'El proxy solo escucha en loopback; Render sigue validando los ID tokens.'
if (Test-Path -LiteralPath $chromeExe) {
  Start-Process -FilePath $chromeExe -ArgumentList @('--new-window', "http://localhost:$webPort/")
}
& $nodeExe $proxyScript
