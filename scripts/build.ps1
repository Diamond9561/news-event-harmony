param(
  [string]$Task = 'assembleHap',
  [string]$BuildMode = 'debug'
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$defaultDevEco = 'D:\devecostudio-windows-26.0.0.461\DevEco Studio'
$devEcoRoot = if ($env:DEVECO_STUDIO_HOME) { $env:DEVECO_STUDIO_HOME } else { $defaultDevEco }
$sourceSdk = Join-Path $devEcoRoot 'sdk'
$hvigor = Join-Path $devEcoRoot 'tools\hvigor\bin\hvigorw.bat'
$jbr = Join-Path $devEcoRoot 'jbr'

if (-not (Test-Path $hvigor) -or -not (Test-Path (Join-Path $sourceSdk 'default\openharmony'))) {
  throw 'DevEco Studio was not found. Set DEVECO_STUDIO_HOME and retry.'
}

$overlay = Join-Path $projectRoot '.build-sdk'
$overlayDefault = Join-Path $overlay 'default'
$overlayOpenHarmony = Join-Path $overlayDefault 'openharmony'
$overlayToolchains = Join-Path $overlayOpenHarmony 'toolchains'
$sourceDefault = Join-Path $sourceSdk 'default'
$sourceOpenHarmony = Join-Path $sourceDefault 'openharmony'

if (-not (Test-Path (Join-Path $overlayToolchains 'restool.exe'))) {
  New-Item -ItemType Directory -Force $overlayToolchains | Out-Null
  Copy-Item (Join-Path $sourceDefault 'sdk-pkg.json') $overlayDefault -Force
  foreach ($name in @('ets', 'js', 'native', 'previewer')) {
    $link = Join-Path $overlayOpenHarmony $name
    if (-not (Test-Path $link)) {
      New-Item -ItemType Junction -Path $link -Target (Join-Path $sourceOpenHarmony $name) | Out-Null
    }
  }
  $hmsLink = Join-Path $overlayDefault 'hms'
  if (-not (Test-Path $hmsLink)) {
    New-Item -ItemType Junction -Path $hmsLink -Target (Join-Path $sourceDefault 'hms') | Out-Null
  }
  Copy-Item (Join-Path $sourceOpenHarmony 'toolchains\*') $overlayToolchains -Recurse -Force

  # Keep native image dependencies beside restool.exe so Windows resolves them reliably.
  Copy-Item (Join-Path $sourceDefault 'hms\toolchains\lib\*.dll') $overlayToolchains -Force
  foreach ($dll in @('libsec_shared.dll', 'libcjson.dll', 'libhilog.dll', 'libskia_canvaskit.dll', 'libjsoncpp.dll')) {
    Copy-Item (Join-Path $sourceOpenHarmony ('previewer\common\bin\' + $dll)) $overlayToolchains -Force
  }
}

$env:DEVECO_SDK_HOME = $overlay
$env:JAVA_HOME = $jbr
$env:PATH = 'C:\Windows\System32;' + $overlayToolchains + ';' + $jbr + '\bin;' + $env:PATH

& $hvigor $Task --mode module -p product=default -p module=entry@default -p buildMode=$BuildMode --no-daemon
exit $LASTEXITCODE
