#Requires -Version 5.1
param(
    [ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version = '0.3.0',
    [string]$Maven = 'mvn.cmd',
    [string]$Jdk = $env:JAVA_HOME
)
$ErrorActionPreference = 'Stop'
$desktop = Split-Path $PSScriptRoot -Parent
$root = Split-Path $desktop -Parent
$web = Join-Path $root 'geo-workbench-web'
$backend = Join-Path $root 'geo-workbench-backend'
$release = Join-Path $desktop "build\$Version"
$stage = Join-Path $release ([guid]::NewGuid().ToString('N'))
$inputDir = Join-Path $stage 'input'
$image = Join-Path $stage 'GeoWorkbench'
$exe = Join-Path $release "GeoWorkbench-$Version.exe"
if (Test-Path $exe) { throw "이미 같은 버전의 설치 파일이 있습니다. $exe" }
if (-not (Test-Path "$Jdk\bin\jpackage.exe")) { throw 'JDK 17 경로를 지정하세요.' }
$env:JAVA_HOME = $Jdk
$env:Path = "$Jdk\bin;$desktop\build\tools\wix;$env:Path"
Get-Command candle.exe, light.exe -ErrorAction Stop | Out-Null
[IO.Directory]::CreateDirectory($inputDir) | Out-Null
# 개발 중인 웹·백엔드 폴더와 분리하여 비밀 설정이나 기존 빌드가 섞이지 않게 한다.
$ui = Join-Path $stage 'web'
[IO.Directory]::CreateDirectory($ui) | Out-Null
foreach ($item in 'index.html','package.json','package-lock.json','tsconfig.json','vite.config.ts','src','guides') {
    Copy-Item -LiteralPath (Join-Path $web $item) -Destination $ui -Recurse
}
# 공개 정적 파일은 실행에 필요한 문서와 라이선스만 포함한다.
[IO.Directory]::CreateDirectory("$ui\public\licenses") | Out-Null
Copy-Item -LiteralPath "$web\public\favicon.svg" -Destination "$ui\public"
Copy-Item -LiteralPath "$web\public\vworld.html" -Destination "$ui\public"
Copy-Item -LiteralPath "$web\public\licenses\jsts-EDL.txt" -Destination "$ui\public\licenses"
Push-Location $ui
try {
    $env:VITE_DEMO = 'false'
    $env:VITE_API_URL = '/api'
    $env:VITE_SENTRY_DSN = ''
    npm.cmd ci --silent --no-audit --no-fund
    if ($LASTEXITCODE) { throw '웹 패키지 설치 실패' }
    npm.cmd run build -- --logLevel error
    if ($LASTEXITCODE) { throw '웹 빌드 실패' }
} finally { Pop-Location }
Copy-Item "$backend\pom.xml" $stage
Copy-Item "$backend\src" $stage -Recurse
Copy-Item "$ui\dist" "$stage\src\main\resources\static" -Recurse
Push-Location $stage
try {
    & $Maven -q -ntp -B package *> maven.log
    if ($LASTEXITCODE) { Get-Content maven.log -Tail 25; throw 'API 빌드 실패' }
    Copy-Item 'target\geo-workbench.jar' $inputDir
    $common = @('--name','GeoWorkbench','--app-version',$Version,'--vendor','geo-workbench')
    & "$Jdk\bin\jpackage.exe" @common --type app-image --dest $stage --input $inputDir --main-jar geo-workbench.jar --java-options '-Dfile.encoding=UTF-8'
    if ($LASTEXITCODE) { throw '앱 이미지 빌드 실패' }
    & "$desktop\scripts\test-image.ps1" -Image $image
    & "$Jdk\bin\jpackage.exe" @common --type exe --app-image $image --dest $release --win-per-user-install --win-menu --win-shortcut --win-upgrade-uuid '4d1053b4-4274-4569-94f7-b9945e54168b'
    if ($LASTEXITCODE -or -not (Test-Path -LiteralPath $exe)) { throw '설치 파일 빌드 실패' }
    $hash = (Get-FileHash $exe -Algorithm SHA256).Hash
    [IO.File]::WriteAllText("$exe.sha256","$hash  $(Split-Path $exe -Leaf)")
    "설치 파일 $exe"
    "SHA256 $hash"
} finally { Pop-Location }
