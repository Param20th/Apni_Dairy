param(
  [string]$FlutterCommand = 'flutter',
  [string]$ConfigFile = '.env'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$projectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $projectRoot
try {
  if (-not (Test-Path -LiteralPath $ConfigFile -PathType Leaf)) {
    throw 'Public Supabase configuration is missing. Copy .env.example to .env and configure it before building.'
  }

  $publicConfig = @{}
  foreach ($line in Get-Content -LiteralPath $ConfigFile) {
    if ([string]::IsNullOrWhiteSpace($line) -or $line.TrimStart().StartsWith('#')) { continue }
    if ($line -notmatch '^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$') {
      throw 'The public configuration file contains an invalid line.'
    }
    $name = $Matches[1]
    $value = $Matches[2].Trim().Trim([char[]]@('"', "'"))
    if ($name -notin @('SUPABASE_URL', 'SUPABASE_ANON_KEY')) {
      throw 'The web build configuration may contain only SUPABASE_URL and SUPABASE_ANON_KEY. Keep server secrets separate.'
    }
    if ($publicConfig.ContainsKey($name)) { throw 'The public configuration contains a duplicate variable.' }
    $publicConfig[$name] = $value
  }

  $url = [string]$publicConfig['SUPABASE_URL']
  $key = [string]$publicConfig['SUPABASE_ANON_KEY']
  $uri = $null
  if (-not [Uri]::TryCreate($url, [UriKind]::Absolute, [ref]$uri) -or
      $uri.Scheme -ne 'https' -or -not $uri.Host.EndsWith('.supabase.co')) {
    throw 'SUPABASE_URL must be a valid HTTPS Supabase project URL.'
  }
  $clientSafeKey = $key -match '^sb_publishable_[A-Za-z0-9_-]+$'
  if (-not $clientSafeKey -and $key.StartsWith('eyJ')) {
    try {
      $parts = $key.Split('.')
      if ($parts.Length -eq 3) {
        $payload = $parts[1].Replace('-', '+').Replace('_', '/')
        $payload = $payload.PadRight($payload.Length + (4 - $payload.Length % 4) % 4, '=')
        $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload)) | ConvertFrom-Json
        $clientSafeKey = $claims.role -eq 'anon'
      }
    } catch { $clientSafeKey = $false }
  }
  if (-not $clientSafeKey) {
    throw 'SUPABASE_ANON_KEY must be a publishable key or legacy anon key. Secret and service-role keys are forbidden in the web build.'
  }

  & $FlutterCommand build web --release --no-wasm-dry-run --no-tree-shake-icons "--dart-define-from-file=$ConfigFile"
  if ($LASTEXITCODE -ne 0) { throw 'Flutter release build failed.' }
  $bundle = Get-Content -LiteralPath 'build/web/main.dart.js' -Raw
  if (-not $bundle.Contains($url) -or -not $bundle.Contains($key)) {
    throw 'The release bundle does not contain its public Supabase configuration. Do not deploy this build.'
  }
  Write-Host 'Release verified: public Supabase configuration is compiled into build/web.'
} finally {
  Pop-Location
}
