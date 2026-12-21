param([Parameter(Mandatory)][string]$Image)
$ErrorActionPreference='Stop'
$listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
$listener.Start()
$port=$listener.LocalEndpoint.Port
$listener.Stop()
$url="http://127.0.0.1:$port"
$env:LOCAL_PORT="$port"
$env:BROWSER='false'
$env:SPRING_PROFILES_ACTIVE='local'
$env:DB_URL="jdbc:sqlite:$(Split-Path $Image -Parent)\smoke.db"
$proc=Start-Process -FilePath "$Image\GeoWorkbench.exe" -PassThru -WindowStyle Hidden
try {
    $ready=$false
    for($i=0;$i -lt 45;$i++){
        if ($proc.HasExited) { throw '앱이 시작 중 종료됐습니다.' }
        try {
            $health=Invoke-RestMethod "$url/api/health" -TimeoutSec 3
            if($health.database -and $health.profile -eq 'local'){ $ready=$true;break }
        } catch { Start-Sleep -Milliseconds 500 }
    }
    if(!$ready){ throw '로컬 DB 상태 검사 실패' }
    $html=Invoke-WebRequest "$url/" -UseBasicParsing
    if(!$html.Content.Contains('id="app"')){ throw '웹 화면 누락' }
    $map=Invoke-WebRequest "$url/vworld.html" -UseBasicParsing -TimeoutSec 5
    if(!$map.Content.Contains('webglMapInit.js.do')){ throw '브이월드 3D 지도 문서 누락' }
    $guide=Invoke-WebRequest "$url/guides/spatial-analysis/index.html" -UseBasicParsing -TimeoutSec 5
    if(!$guide.Content.Contains('GeoPackage')){ throw '검수 저장 안내 누락' }
    $icon=Invoke-WebRequest "$url/favicon.svg" -UseBasicParsing -TimeoutSec 5
    if($icon.Headers['Content-Type'] -notmatch 'image/svg\+xml'){ throw '탭 아이콘 누락' }
    $license=Invoke-WebRequest "$url/licenses/jsts-EDL.txt" -UseBasicParsing -TimeoutSec 5
    if(!$license.Content.Contains('Eclipse Distribution License')){ throw '스냅 검수 라이선스 누락' }
    $modelNotice=Invoke-WebRequest "$url/licenses/chat-model.txt" -UseBasicParsing -TimeoutSec 5
    if(!$modelNotice.Content.Contains('GGUF') -or !$modelNotice.Content.Contains('Qwen')){ throw '기기 모델 출처 문서 누락' }
    $xy=Invoke-RestMethod "$url/api/convert" -ContentType 'application/json' -Method Post -Body '{"from":4326,"to":5186,"points":[[127,38]]}'
    if([Math]::Abs($xy[0][0]-200000) -gt 0.01){ throw '좌표 변환 실패' }
    '실행 이미지의 웹 화면, SQLite와 좌표 변환 검사 통과'
} finally {
    if(!$proc.HasExited){ Stop-Process -Id $proc.Id; $proc.WaitForExit() }
}
