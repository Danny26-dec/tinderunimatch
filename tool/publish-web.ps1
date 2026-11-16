param([string]$ApiUrl='https://tinderunimatch.onrender.com',[string]$RequiredFeature='')
$ErrorActionPreference='Stop'
$matchuUri=[Uri]$ApiUrl
if ($matchuUri.Scheme -ne 'https' -or $matchuUri.UserInfo -or $matchuUri.Query -or $matchuUri.Fragment -or $matchuUri.IsLoopback) { throw 'Se requiere la URL HTTPS pública, sin credenciales ni parámetros.' }
$matchuRoot=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
Push-Location -LiteralPath $matchuRoot
try {
  & node tool/check-public-backend.cjs $ApiUrl $RequiredFeature
  if ($LASTEXITCODE -ne 0) { throw 'El backend público no pasó la comprobación. No se publica.' }
  # Windows PowerShell 5 converts native stderr warnings into terminating errors
  # under Stop. Flutter's successful optional Wasm notice must not abort delivery.
  $matchuPreviousErrorAction = $ErrorActionPreference
  try {
    $ErrorActionPreference = 'Continue'
    & flutter build web --release --no-web-resources-cdn "--dart-define=MATCHU_API=$($ApiUrl.TrimEnd('/'))"
    $matchuBuildExit = $LASTEXITCODE
  }
  finally { $ErrorActionPreference = $matchuPreviousErrorAction }
  if ($matchuBuildExit -ne 0) { throw 'Falló la compilación. Hosting se conserva.' }
  & node tool/version-web-build.cjs
  if ($LASTEXITCODE -ne 0) { throw 'Falló el versionado de los archivos Web. No se publica.' }
  & node tool/check-secret-isolation.cjs
  if ($LASTEXITCODE -ne 0) { throw 'Falló la revisión de secretos. No se publica.' }
  & npx.cmd firebase deploy --only hosting --project base-af85d --non-interactive
  if ($LASTEXITCODE -ne 0) { throw 'Firebase Hosting no confirmó la publicación.' }
}
finally { Pop-Location }
