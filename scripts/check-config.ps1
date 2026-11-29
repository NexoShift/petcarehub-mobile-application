# Valida la configuración obligatoria antes de compilar. La usan deploy-web.ps1
# y distribute-android.ps1; no se ejecuta sola.
param(
  [string]$ApiBaseUrl,
  [string]$GoogleWebClientId
)

if ([string]::IsNullOrWhiteSpace($ApiBaseUrl)) {
  throw "Falta API_BASE_URL (ej.: https://petcarehub-api....azurecontainerapps.io/api/v1)."
}
if (-not $ApiBaseUrl.StartsWith('https://')) {
  throw "API_BASE_URL debe ser https para publicar: $ApiBaseUrl"
}
if ([string]::IsNullOrWhiteSpace($GoogleWebClientId) -or -not $GoogleWebClientId.EndsWith('.apps.googleusercontent.com')) {
  throw "Falta GOOGLE_WEB_CLIENT_ID (el Client ID web de Google, el mismo de GOOGLE_CLIENT_ID del backend)."
}
