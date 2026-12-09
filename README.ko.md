<p align="center">
  <img src="docs/images/logo.png" width="96" alt="Blinders 아이콘">
</p>

<h1 align="center">Blinders</h1>

<p align="center">
  <b>쓰는 창만 밝게 둡니다.</b><br>
  집중을 위한 작은 맥 앱입니다. 앞 창은 밝고, 나머지는 어두워집니다.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14 이상">
  <img src="https://img.shields.io/badge/version-0.1.2-FFB020" alt="버전 0.1.2">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT 라이선스">
  <img src="https://img.shields.io/badge/size-~1%20MB-lightgrey" alt="약 1 MB">
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <b>한국어</b> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <img src="docs/images/settings-ko.png" width="640" alt="Blinders 설정">
</p>

## 왜

경주마의 차안대처럼, 지금 쓰는 창만 밝고 나머지 책상은 조용해집니다. 다른 창과 바탕화면은 그대로 있습니다. 어두울 뿐입니다. 계정과 수집 데이터는 없습니다.

## 기능

- **집중 딤.** 앞 창은 밝게, 다른 창과 바탕화면은 모든 화면에서 어둡게. 막은 클릭을 받지 않습니다.
- **메뉴 막대와 독은 밝게 둡니다.** 막은 일반 창 높이라서 메뉴 막대와 독이 그 위에 남습니다.
- **어둡기**는 10%에서 90%까지. 기본값은 50%입니다. 다음 실행 때 저장값은 10% 단위로 내림합니다.
- **일시정지**는 10분 또는 1시간입니다. 남은 시간은 분 단위로 올리고, 최소 1분으로 보입니다. 종료하면 잊습니다. **다시 켜기**는 미리 끝냅니다.
- **로그인 시 실행**은 앱을 `/Applications`에 넣은 뒤 쓸 수 있습니다. 코드가 폴더를 검사하지는 않습니다. macOS가 거절하면 앱 페이지에 오류가 나옵니다.
- **메뉴 막대와 독.** 각각 보이거나 숨길 수 있습니다. 둘 중 하나는 켜 둡니다. 둘 다 꺼진 채로 저장돼 있으면 둘 다 다시 켭니다.
- **바탕화면을 클릭**하면 막이 걷힙니다. 창이 없는 Finder일 때입니다. Finder 창은 다른 창처럼 밝게 남습니다. 창을 다시 고르면 막이 돌아옵니다.
- **Finder가 아닌 앞 앱에 창이 없으면** 모든 화면을 어둡게 합니다. 뒤 앱을 쓰는 창으로 보지 않기 위해서입니다.
- **큰 앞 창.** 한 화면 면적의 90%를 넘기면 그 화면은 밝게 둡니다. 다른 화면은 계속 어둡습니다. 두 화면이 모두 해당하면 Blinders가 먼저 본 화면만 밝게 둡니다.
- **손쉬운 사용.** 허용 전에는 어둡게 하지 않습니다. 화면 기록 권한은 쓰지 않습니다. 꺼진 채로 실행하면 설정이 열립니다.
- **실행 중인 것은 하나.** 다시 열면 이미 떠 있는 Blinders의 설정이 열립니다.

## 받기

1. [Releases](../../releases)에서 `Blinders-0.1.2.zip`을 받습니다.
2. 압축을 풀고 `Blinders.app`을 `/Applications`로 옮깁니다.
3. 앱을 오른쪽 클릭해서 **열기**를 두 번 누릅니다. 아직 공증되지 않아 첫 실행만 이렇게 합니다.
4. **시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용**에서 Blinders를 켭니다. 이미 켜져 있는데 어두워지지 않으면 한 번 끄고 다시 켭니다.

Dock 아이콘은 반쪽은 밝고 반쪽은 어두운 창입니다. Dock 아이콘이나 메뉴막대의 **B**를 누르면 설정이 열립니다.

## 빌드

Swift 도구 5.9, macOS 14 이상.

```bash
./scripts/bundle.sh
open build/Blinders.app
```

`scripts/bundle.sh`는 릴리스 바이너리를 만들고, `Info.plist`와 `Resources/AppIcon.icns`로 `build/Blinders.app`을 만든 뒤 `com.joonit.blinders`로 임시 서명합니다. 환경 변수는 없습니다.

새로 빌드하면 서명이 바뀌므로, 손쉬운 사용을 끄고 다시 켜야 합니다.

```bash
swift test
swift run Blinders --self-check
```

`swift test`는 창을 열지 않고 딤 규칙만 검사합니다. `--self-check`는 앞 앱을 막 대상으로 어떻게 바꿀지만 확인하고 끝납니다. 손쉬운 사용을 묻지 않습니다.

소스 배치: [docs/structure.md](docs/structure.md).

## 라이선스

[MIT](LICENSE) © 2026 Joonit
