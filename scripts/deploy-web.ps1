# Compila la versión web y la publica en Firebase Hosting.
#
#   .\scripts\deploy-web.ps1
#
# Lee API_BASE_URL y GOOGLE_WEB_CLIENT_ID de las variables de entorno, o se pasan:
#   .\scripts\deploy-web.ps1 -ApiBaseUrl https://.../api/v1 -GoogleWebClientId 123-abc.apps.googleusercontent.com
param(
  [string]$ApiBaseUrl = $env:API_BASE_URL,
  [string]$GoogleWebClientId = $env:GOOGLE_WEB_CLIENT_ID
)
$ErrorActionPreference = 'Stop'
& "$PSScriptRoot\check-config.ps1" -ApiBaseUrl $ApiBaseUrl -GoogleWebClientId $GoogleWebClientId

flutter build web --release `
  --dart-define=API_BASE_URL=$ApiBaseUrl `
  --dart-define=GOOGLE_WEB_CLIENT_ID=$GoogleWebClientId
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

firebase deploy --only hosting
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
