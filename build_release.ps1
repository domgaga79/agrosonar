$ErrorActionPreference = 'Stop'

$project = Split-Path -Parent $MyInvocation.MyCommand.Path
$out = Join-Path $env:USERPROFILE 'Downloads\AgroSonar-0.5.6-pacote-unificado'
$webZip = Join-Path $out 'AgroSonar-0.5.6-site.zip'
$apkOut = Join-Path $out 'AgroSonar-0.5.6.apk'
$aabOut = Join-Path $out 'AgroSonar-0.5.6.aab'

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter não foi encontrado no PATH. Abra o terminal configurado com Flutter e tente novamente.'
}
if (-not (Test-Path (Join-Path $project 'android\key.properties'))) {
  throw 'A chave de assinatura da Play não está configurada. Mantenha android\key.properties e a keystore fora do ZIP/Git e copie-os para este projeto.'
}

New-Item -ItemType Directory -Path $out -Force | Out-Null
$previousPlayRelease = $env:ORG_GRADLE_PROJECT_playRelease
try {
  Set-Location $project
  $env:ORG_GRADLE_PROJECT_playRelease = 'true'
  flutter clean
  flutter pub get
  flutter build web --release --dart-define=API_URL=https://api.agroradar.org
  flutter build apk --release --dart-define=API_URL=https://api.agroradar.org
  flutter build appbundle --release --dart-define=API_URL=https://api.agroradar.org

  Copy-Item (Join-Path $project 'build\app\outputs\flutter-apk\app-release.apk') $apkOut -Force
  Copy-Item (Join-Path $project 'build\app\outputs\bundle\release\app-release.aab') $aabOut -Force
  if (Test-Path $webZip) { Remove-Item -LiteralPath $webZip -Force }
  Compress-Archive -Path (Join-Path $project 'build\web\*') -DestinationPath $webZip -Force

  Get-Item $apkOut, $aabOut, $webZip | Select-Object FullName, Length
}
finally {
  if ($null -eq $previousPlayRelease) {
    Remove-Item Env:ORG_GRADLE_PROJECT_playRelease -ErrorAction SilentlyContinue
  } else {
    $env:ORG_GRADLE_PROJECT_playRelease = $previousPlayRelease
  }
}