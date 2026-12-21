# Windows용 geo-workbench

[설치 파일과 SHA256](https://github.com/jsb3182/geo-workbench-desktop/releases/latest)을 내려받는다. Windows x64 사용자별 설치 프로그램이며 Temurin 17 런타임을 포함한다. 개인 코드 서명 인증서가 없어 서명하지 않았다. 설치 전에 PowerShell에서 `Get-FileHash .\GeoWorkbench-0.2.2.exe -Algorithm SHA256` 결과를 배포한 체크섬과 대조한다.

시작 메뉴의 GeoWorkbench를 실행하면 로컬 전용 주소의 임의 포트에서 브라우저가 열린다. 창을 닫아도 서버 프로세스는 남으므로 사용 후 작업 관리자에서 GeoWorkbench를 종료한다. 검수 기록은 사용자 홈 `.geo-workbench/app.db`에 남는다. GIS_FOLDER로 로컬 파일 폴더를 지정할 수 있다.

- 기본 지도에는 가상 도형만 사용한다. 실제 지도와 주소 검색에는 허용된 도메인의 브이월드 키를 사용한다. 키는 화면에서 입력한다.
- **스냅 검수**에서는 GeoJSON, SHP와 좌표계 파일, SHP ZIP, GeoPackage를 섞어 면 레이어를 최대 8개까지 연다. 파일을 합쳐 20MB까지 처리하며 원본은 수정하지 않는다. 검수는 브라우저에서 실행한다. 결과에서 GeoJSON의 ID, SHP의 레코드 번호와 GeoPackage의 정수 기본키를 확인할 수 있다. 양 끝이 붙은 대향 경계는 중앙의 5cm 초과 틈새도 찾는다.
- 0.2.2부터 배경지도 요청이 늦게 실패해도 입력값 오류를 먼저 표시한다.
- [geocoder-kr](https://github.com/gisman/geocoder-kr)은 [CC BY-NC 4.0](https://github.com/gisman/geocoder-kr/blob/main/LICENSE) 비상업적 무료 이용 조건에 따라 별도 설치한다. [서비스 설명](https://geocoder.gimi9.com/doc/)을 참고한다. DB는 E:\geo_ai_data\geocoder_db에서만 관리하며 실행 코드는 D:에 둔다. 사이드카가 http://127.0.0.1:4002 에서 응답하지 않으면 안내를 표시하고 주소 조회 시 브이월드로 전환한다. 외부 조회를 허용할 수 없는 주소는 입력하지 않는다.
- Ollama의 qwen3:8b가 실행 가능하면 선택 위치를 로컬에서 요약한다. 모델, 학습 데이터, API 키와 지오코더 DB는 설치 파일에 없다.

## 빌드

허브 아래 web, backend, desktop 저장소가 나란히 있어야 한다. Node 24, Maven 3.9, JDK 17, [WiX 3.14.1](https://github.com/wixtoolset/wix3/releases/tag/wix3141rtm)의 candle.exe와 light.exe가 필요하다. 도구를 PATH에 넣거나 WiX 압축 파일을 build/tools/wix 아래에 푼다.

```powershell
.\scripts\build-exe.ps1 -Version 0.3.0
```

독립적인 임시 빌드 폴더에서 웹과 API를 통합하고 실행 이미지를 검사한다. 같은 버전의 기존 설치 파일은 덮어쓰지 않는다.

### 설치 없이 실행 이미지 검사

기존 웹 `node_modules`, JDK 17, 로컬 Maven 캐시가 준비된 경우 `.\scripts\build-exe.ps1 -VerifyImage`로 시연용 앱 이미지만 만들 수 있다. 필요할 때 `-Maven`과 `-Jdk`로 기존 경로를 지정한다. 이 모드는 npm 설치를 실행하지 않는다. 임시 스테이지의 패키지 연결은 웹 빌드 직후 해제하며 Maven은 오프라인으로 실행한다. WiX나 설치 파일 생성은 사용하지 않는다.

Vite 설정의 공개 파일 처리기와 기기 모델의 출처 문서를 스테이지에 포함한다. 실제 가중치, 인증 설정과 사용자 DB는 포함하지 않는다. 2026-12-21에는 기존 0.3.0 이미지에서 모델 출처 문서가 404였고 새 로컬 이미지에서는 응답과 내용을 확인했다. 기존 설치 파일은 교체하지 않았다.

## 0.3.0 빌드 확인

빌드에 검수 가이드와 탭 아이콘을 포함한다. 실행 이미지 검사는 웹 화면, 공간분석 안내, 아이콘, 라이선스, 좌표 변환, 로컬 DB를 확인한다. 보정 기능을 검증할 때는 시험 DB를 쓰는 실행 이미지의 루프백 주소를 TEST_URL로 지정하고 웹 저장소에서 `npm test -- tests/snap-save.spec.ts`를 실행한다. 원본 파일과 사용자 계정의 작업 DB는 시험에 사용하지 않는다.
