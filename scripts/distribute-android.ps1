# Compila el APK de release y lo envía a los testers de Firebase App Distribution.
#
#   .\scripts\distribute-android.ps1 -FirebaseAppId 1:1234567890:android:abc123
#
# Además de API_BASE_URL y GOOGLE_WEB_CLIENT_ID (variables de entorno o parámetros),
# necesita el App ID de Android de Firebase (Configuración del proyecto > Tus apps)
# y el grupo de testers creado en App Distribution.
param(
  [string]$ApiBaseUrl = $env:API_BASE_URL,
  [string]$GoogleWebClientId = $env:GOOGLE_WEB_CLIENT_ID,
  [string]$FirebaseAppId = $env:FIREBASE_ANDROID_APP_ID,
  [string]$Groups = 'testers',
  [string]$ReleaseNotes = ''
)
$ErrorActionPreference = 'Stop'
& "$PSScriptRoot\check-config.ps1" -ApiBaseUrl $ApiBaseUrl -GoogleWebClientId $GoogleWebClientId
if ([string]::IsNullOrWhiteSpace($FirebaseAppId)) {
  throw "Falta el App ID de Android de Firebase (-FirebaseAppId o FIREBASE_ANDROID_APP_ID)."
}
if (-not (Test-Path "$PSScriptRoot\..\android\key.properties")) {
  Write-Warning "No existe android\key.properties: el APK se firmará con la clave debug."
}

flutter build apk --release `
  --dart-define=API_BASE_URL=$ApiBaseUrl `
  --dart-define=GOOGLE_WEB_CLIENT_ID=$GoogleWebClientId
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ([string]::IsNullOrWhiteSpace($ReleaseNotes)) {
  $version = (Select-String -Path "$PSScriptRoot\..\pubspec.yaml" -Pattern '^version:\s*(.+)$').Matches[0].Groups[1].Value
  $ReleaseNotes = "PetCare Hub $version"
}

firebase appdistribution:distribute build\app\outputs\flutter-apk\app-release.apk `
  --app $FirebaseAppId `
  --groups $Groups `
  --release-notes $ReleaseNotes
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
