$ErrorActionPreference = 'Stop'
$matchuRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$webPort = 64091
$backendPort = 8788
$firebasePorts = @(8080, 9099, $backendPort, $webPort)
$nodeExe = (Get-Command node.exe -ErrorAction Stop).Source
$firebaseCli = Join-Path $matchuRoot 'node_modules\firebase-tools\lib\bin\firebase.js'
if (-not (Test-Path -LiteralPath $firebaseCli)) {
  throw 'Faltan las dependencias locales. Ejecuta npm ci antes de iniciar MatchU.'
}

foreach ($port in $firebasePorts) {
  $probe = [Net.Sockets.TcpClient]::new()
  try {
    $probe.Connect('127.0.0.1', $port)
    throw "El puerto $port ya está en uso. Cierra el servicio anterior antes de iniciar MatchU local."
  }
  catch [Net.Sockets.SocketException] { }
  finally { $probe.Dispose() }
}

$temporaryId = [guid]::NewGuid().ToString('N')
$logRoot = Join-Path ([IO.Path]::GetTempPath()) "matchu-local-$temporaryId"
New-Item -ItemType Directory -Path $logRoot | Out-Null
$firebaseProcess = $null
$backendProcess = $null
$environmentNames = @(
  'JAVA_HOME', 'PATH', 'MATCHU_ENV',
  'FIRESTORE_EMULATOR_HOST', 'FIREBASE_AUTH_EMULATOR_HOST'
)
$previousEnvironment = @{}
foreach ($name in $environmentNames) {
  $previousEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}

function Stop-StartedProcessTree([System.Diagnostics.Process] $process) {
  if ($null -eq $process) { return }
  try {
    if (-not $process.HasExited) {
      & taskkill.exe /PID $process.Id /T /F | Out-Null
    }
  }
  catch { }
}

function Wait-ForPort([int] $port, [System.Diagnostics.Process] $process, [int] $timeoutSeconds = 90) {
  $until = [DateTime]::UtcNow.AddSeconds($timeoutSeconds)
  do {
    if ($process.HasExited) {
      throw "El servicio requerido para el puerto $port se detuvo durante el arranque. Revisa los registros temporales de esta sesión."
    }
    $probe = [Net.Sockets.TcpClient]::new()
    try {
      $probe.Connect('127.0.0.1', $port)
      return
    }
    catch [Net.Sockets.SocketException] { Start-Sleep -Milliseconds 300 }
    finally { $probe.Dispose() }
  } while ([DateTime]::UtcNow -lt $until)
  throw "El puerto $port no quedó disponible dentro del tiempo esperado."
}

try {
  $javaHome = 'C:\Program Files\Android\Android Studio\jbr'
  if (Test-Path -LiteralPath (Join-Path $javaHome 'bin\java.exe')) {
    $env:JAVA_HOME = $javaHome
    $env:PATH = "$javaHome\bin;$env:PATH"
  }

  $firebaseProcess = Start-Process -FilePath $nodeExe `
    -ArgumentList @($firebaseCli, 'emulators:start', '--only', 'auth,firestore', '--project', 'demo-matchu') `
    -WorkingDirectory $matchuRoot -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput (Join-Path $logRoot 'firebase-out.log') `
    -RedirectStandardError (Join-Path $logRoot 'firebase-error.log')
  Wait-ForPort 9099 $firebaseProcess
  Wait-ForPort 8080 $firebaseProcess

  $env:MATCHU_ENV = 'emulator'
  $env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080'
  $env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
  $backendProcess = Start-Process -FilePath $nodeExe `
    -ArgumentList @('server/index.cjs') -WorkingDirectory $matchuRoot `
    -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput (Join-Path $logRoot 'backend-out.log') `
    -RedirectStandardError (Join-Path $logRoot 'backend-error.log')
  Wait-ForPort $backendPort $backendProcess

  $health = Invoke-RestMethod -Uri "http://127.0.0.1:$backendPort/healthz" -TimeoutSec 5
  if ($health.status -ne 'ok' -or $health.project -ne 'demo-matchu') {
    throw 'El backend local no confirmó el proyecto aislado demo-matchu.'
  }
  Write-Host "Backend local aislado: http://127.0.0.1:$backendPort (proyecto demo-matchu)."
  Write-Host "Abriendo MatchU en Chrome: http://localhost:$webPort/"
  Push-Location -LiteralPath $matchuRoot
  try {
    & flutter run -d chrome --release --no-web-resources-cdn `
      --web-port $webPort --web-hostname localhost `
      '--dart-define=MATCHU_FIREBASE_EMULATORS=true' `
      "--dart-define=MATCHU_API=http://127.0.0.1:$backendPort"
    if ($LASTEXITCODE -ne 0) { throw "Flutter Web finalizó con código $LASTEXITCODE." }
  }
  finally { Pop-Location }
}
finally {
  Stop-StartedProcessTree $backendProcess
  Stop-StartedProcessTree $firebaseProcess
  foreach ($name in $environmentNames) {
    [Environment]::SetEnvironmentVariable($name, $previousEnvironment[$name], 'Process')
  }
  Write-Host "Registros locales temporales: $logRoot"
}
