# S2-LP SPI 패킷 파서

S2-LP 무선 트랜시버의 SPI 통신 패킷을 파싱하고 분석하는 Flutter 데스크톱 애플리케이션입니다.

## 주요 기능

- TXT 파일에서 SPI 패킷 데이터 로드
- 패킷 자동 파싱 및 분석
  - TX/RX 방향 구분
  - 헤더 바이트 분석 (읽기/쓰기, 명령/주소)
  - 레지스터 주소 및 이름 매핑
  - 데이터 바이트 추출
- 상세 분석 보고서 생성 (TXT)
- 구조화된 데이터 내보내기 (CSV)
- 실시간 패킷 통계 표시

## 설치 방법

### 사전 요구사항

- Flutter SDK 3.0.0 이상
- Dart SDK 3.0.0 이상

### 의존성 설치

```bash
flutter pub get
```

### 실행

```bash
flutter run -d windows  # Windows
flutter run -d macos    # macOS
flutter run -d linux    # Linux
```

## 사용 방법

1. **파일 열기**: 'TXT 파일 열기' 버튼을 클릭하여 S2-LP SPI 패킷 데이터가 포함된 TXT 파일을 선택합니다.

2. **패킷 확인**: 로드된 패킷 목록을 스크롤하며 각 패킷의 상세 정보를 확인합니다.
   - 패킷 카드를 클릭하면 상세 정보가 펼쳐집니다
   - TX/RX 방향, 레지스터 정보, 데이터 값 등을 확인할 수 있습니다

3. **보고서 저장**: 
   - **TXT 보고서**: 'TXT 보고서 저장' 버튼을 클릭하여 상세 분석 보고서를 텍스트 파일로 저장
   - **CSV 데이터**: 'CSV 데이터 저장' 버튼을 클릭하여 엑셀에서 열 수 있는 구조화된 데이터로 저장

## 입력 파일 형식

TXT 파일은 다음과 같은 형식이어야 합니다:

```
S2LP SPI TX[000] : 
S2LP SPI RX[000] : 
S2LP SPI TX[003] : 01F100
S2LP SPI RX[003] : 5201C1
S2LP SPI TX[003] : 01F000
S2LP SPI RX[003] : 520103
```

각 줄의 형식:
- `S2LP SPI` - 고정 프리픽스
- `TX` 또는 `RX` - 전송/수신 방향
- `[숫자]` - 시퀀스 번호
- `:` 뒤에 헥스 데이터

## 출력 파일

### TXT 보고서
상세한 분석 보고서가 포함됩니다:
- 전체 패킷 통계
- 각 패킷의 상세 분석
- 레지스터명, 작업 유형, 데이터 값

### CSV 파일
다음 컬럼을 포함합니다:
- 번호
- 방향 (TX/RX)
- 시퀀스
- 원본 데이터
- 헤더 (Hex)
- 작업 (Read/Write)
- 유형 (Register/Command)
- 주소
- 레지스터명
- 데이터 바이트
- 설명

## 프로젝트 구조

```
s2lp_parser/
├── lib/
│   ├── main.dart                 # 앱 진입점
│   ├── models/
│   │   └── spi_packet.dart       # 패킷 데이터 모델
│   ├── services/
│   │   ├── file_service.dart     # 파일 입출력 서비스
│   │   └── parser_service.dart   # 패킷 파싱 로직
│   └── screens/
│       └── home_screen.dart      # 메인 화면 UI
├── pubspec.yaml
└── README.md
```

## 지원되는 S2-LP 레지스터

현재 다음 레지스터들이 자동으로 인식됩니다:
- GPIO 설정 레지스터 (0x00-0x03)
- 신디사이저 레지스터 (0x05-0x08)
- 장치 정보 레지스터 (0xF0-0xF1)
- 인터럽트 상태 레지스터 (0xFA-0xFD)

기타 레지스터는 주소로 표시됩니다.

## 패킷 구조 설명

S2-LP SPI 패킷의 첫 바이트(헤더):
- **비트 7 (MSB)**: A/C 비트
  - 0 = 주소 (Address)
  - 1 = 명령 (Command)
- **비트 0 (LSB)**: W/R 비트
  - 0 = 쓰기 (Write)
  - 1 = 읽기 (Read)
- **비트 1-6**: 0으로 설정

## 라이선스

이 프로젝트는 교육 및 개발 목적으로 제공됩니다.

## 참고 문서

- S2-LP 데이터시트: STMicroelectronics DS11896
- SPI 통신 프로토콜: 섹션 9.1