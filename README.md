# WeChat Native Translator

An independent WeChat client for macOS and Windows with built-in translation. It connects through Agent WeChat and signs in with a QR code approved in the WeChat mobile app.

## 다운로드

| 운영체제 | 지원 환경 | 실행 파일 | 안내 |
| --- | --- | --- | --- |
| Windows v0.1.36 | Windows 10/11 x64 | [Windows EXE 다운로드](https://github.com/Tommy-kim77/WeChat-Native-Translator/releases/download/windows-v0.1.36/WeChat-Native-Translator-Windows-v0.1.36-x64.exe) | [Windows 사용 방법](#windows-v0136-사용-방법) |
| macOS v0.2.14 | Apple Silicon, macOS 15 이상 | [macOS ZIP 다운로드](https://github.com/Tommy-kim77/WeChat-Native-Translator/releases/download/macos-v0.2.14/WeChat-Native-Translator-v0.2.14-macOS.zip) | [macOS 릴리스](https://github.com/Tommy-kim77/WeChat-Native-Translator/releases/tag/macos-v0.2.14) |

[macOS v0.2.14 소스](https://github.com/Tommy-kim77/WeChat-Native-Translator/tree/codex/release/v0.2.14) · [Windows v0.1.36 소스](https://github.com/Tommy-kim77/WeChat-Native-Translator/tree/codex/windows/v0.1.36/windows)

## Windows v0.1.36 사용 방법

1. 위 표에서 Windows EXE를 내려받아 실행하세요. 통신 엔진은 EXE에 포함되어 있습니다.
2. 앱에서 **QR 로그인**을 누르고 휴대폰 위챗으로 QR 코드를 스캔해 로그인을 승인하세요.
3. 번역을 사용하려면 **언어 설정**에 본인의 DeepL API 키를 등록하세요. 번역할 메시지 내용은 DeepL로 전송됩니다.

Windows 릴리스 페이지의 **Assets**에서도 동일한 EXE를 받을 수 있습니다. [Windows 릴리스](https://github.com/Tommy-kim77/WeChat-Native-Translator/releases/tag/windows-v0.1.36) · [Windows v0.1.36 소스](https://github.com/Tommy-kim77/WeChat-Native-Translator/tree/codex/windows/v0.1.36/windows)

## Features

- Automatically translate Korean, English and Simplified Chinese messages, including quoted replies, into the selected incoming language.
- Use the macOS preferred language for the app interface and the initial incoming translation. Open Language settings to choose the interface language, incoming translation and outgoing translation separately. The app remembers each selection.
- Apple Translation is the default and needs no API key. To use DeepL, choose it in Language settings and verify your own [DeepL API key](https://developers.deepl.com/docs/getting-started/auth). The app stores the key in macOS Keychain. DeepL receives the text it translates, and those requests count toward your DeepL API usage.
- Open the translation menu in the chat header to choose languages or toggle automatic translation. When it is on, Enter sends the original immediately if the input matches the outgoing language (Korean, Chinese or English); otherwise it previews the outgoing translation. Edit the preview if needed, then press Enter or click Send. When it is off and there is no preview, Enter sends the draft directly. The translation button can still create a preview. Use Shift+Enter for a new line.
- Browse chats in the order provided by the local WeChat engine, with conversation names, latest-message previews, contact photos and group avatars. In All, directory entries without a synced chat appear below the chats.
- Right-click a chat to remove it from the app's list. Use Removed chats in the sidebar to restore a chat. Chat history is kept.
- In group chats, incoming messages show the sender's WeChat display name and profile photo when available. Search any conversation's locally synced message history using the magnifying glass.
- Use the message's `…` menu to copy the original text, quote a message, hide a message in this app, or ask WeChat to recall a message you sent. WeChat determines recall eligibility.
- In a group, type `@` and choose a member to send a WeChat mention. Use the `…` button to view members and invite contacts. In a direct chat, use `…` to refresh the contact name from WeChat or set a display nickname for this app.
- Clear unread counts when opening a conversation, send files, and save available attachments.

## Build on macOS

Version 0.2.14 targets Apple Silicon and macOS 15 or later. Install the Xcode command-line tools and obtain the Apple Silicon `wx` binary from [Agent WeChat v2.3.0](https://github.com/thisnick/agent-wechat/releases/tag/v2.3.0). Follow the upstream [binary verification instructions](https://thisnick.github.io/agent-wechat/setup/install/) and make the downloaded file executable. From this directory run:

```sh
bash build.sh /absolute/path/to/wx-v2.3.0-darwin-arm64
```

The build prints the app bundle path and saves the ZIP under `Releases/` by default. The app filename and window title include the version. Pass a second argument to choose another ZIP path. If the verified engine is already at `Dependencies/wx`, run `bash build.sh` without arguments. The script signs the app ad hoc for local development. Public macOS binary distribution is a separate release step.

Open the built app, scan its QR code with the WeChat mobile app, and approve sign-in. Apple Translation may prompt you to download the languages you use. The app stores its engine profile under `~/Library/Application Support/WeChat Native Translator`. Keep that directory private, as it contains local account and chat data. A fresh profile displays the history synced to that profile.

## Project status

This branch contains the macOS source. The Windows source is published on its own version branch linked above. This is a community project unaffiliated with Tencent or WeChat. The connection engine is developed by [Agent WeChat](https://github.com/thisnick/agent-wechat) and its license is included in [AGENT-WECHAT-LICENSE](AGENT-WECHAT-LICENSE).

## 한국어 안내

위챗 모바일 앱으로 QR을 스캔하면 맥에서 대화할 수 있습니다. 앱 화면과 받는 메시지의 기본 번역 언어는 맥의 선호 언어를 따릅니다. **언어 설정**에서 앱 화면, 받는 메시지 번역, 보내는 메시지 번역을 각각 선택할 수 있으며 앱을 다시 실행해도 설정이 유지됩니다. 한국어·영어·중국어 간 자동 번역과 인용 답장을 지원합니다. 입력 언어가 보내는 메시지 번역 언어와 같으면 Enter 한 번으로 원문을 바로 보냅니다. 다른 언어이면 Enter를 누르면 번역문이 표시됩니다. 번역문을 직접 수정한 뒤 Enter를 누르거나 **전송**을 클릭하면 수정한 내용이 전송됩니다. Shift+Enter는 줄바꿈입니다. 대화방 이름은 원문 그대로 표시하며 파일 송수신을 지원합니다.

현재 버전은 Apple Silicon 맥과 macOS 15 이상용입니다. 빌드에는 Xcode 명령줄 도구와 위에서 안내한 Agent WeChat `wx` 실행 파일이 필요합니다.

대화 상단의 **자동 번역** 메뉴에서 번역 언어를 선택하고 자동 번역을 켜거나 끌 수 있습니다. 자동 번역이 꺼져 있고 미리보기가 없으면 Enter로 원문을 바로 보냅니다. 입력란의 번역 아이콘을 누르면 수동으로 미리보기를 만들 수 있습니다.

웹 주소만 입력하면 자동 번역이 켜져 있어도 Enter로 바로 보냅니다. 문장에 웹 주소가 섞여 있으면 주소를 그대로 두고 문장을 번역합니다.

대화방을 우클릭해 **대화 목록에서 삭제**를 선택하면 이 앱의 목록에서 숨겨집니다. 왼쪽의 **삭제한 대화방**에서 방별로 복원할 수 있으며, 대화 기록은 보관됩니다.

Mac 창의 빨간 닫기 버튼은 창을 Dock으로 최소화합니다. 앱을 종료하려면 **⌘Q**를 누르세요.

그룹에서 받은 메시지 위에 보낸 사람 이름과 프로필 사진을 표시합니다. 돋보기로 이 기기에 동기화된 대화 기록을 검색할 수 있습니다. 말풍선 옆 `…` 메뉴에서 복사, 인용 답장, 이 앱에서 숨기기를 사용할 수 있습니다. 내가 보낸 메시지는 위챗이 허용하는 경우 상대방 화면에서도 회수할 수 있습니다.

Apple 번역이 기본값입니다. DeepL을 사용하려면 **언어 설정 → 번역 엔진**에서 DeepL을 선택하고 본인의 DeepL API 키를 확인·저장하세요. 키는 macOS 키체인에 저장됩니다. DeepL을 선택한 동안 번역하는 텍스트는 DeepL 서버로 전송되며 API 사용량이 차감됩니다.

macOS v0.2.13에서는 한·중·영 입력이 전송 언어와 같으면 Enter 한 번으로 전송합니다. `OK`, `Hi`, `Invoice` 같은 짧은 영어도 영어로 처리하며, 같은 언어 전송에는 번역 API나 DeepL 키가 필요하지 않습니다. 번역 아이콘으로 미리보기를 직접 만들고 수정한 경우에는 수정한 내용을 전송합니다.

Windows의 같은 언어 즉시 전송 수정은 [작업 브랜치](https://github.com/Tommy-kim77/WeChat-Native-Translator/tree/codex/windows/same-language-enter/windows)에 등록되어 있습니다. Windows v0.1.37 실행 검증과 배포는 대기 중이며, 현재 다운로드 가능한 Windows 릴리스는 v0.1.36입니다.

macOS v0.2.13에서는 메시지와 파일 전송 결과를 초기에 0.1초부터 확인하고, 오래 걸리는 작업은 점차 확인 간격을 늘립니다. 전송 성공 후 대화 화면은 즉시 새로 읽으며, 위챗 메시지 저장이 조금 늦으면 2초 동안 빠르게 다시 확인합니다. 파일 준비·업로드·위챗 전송 단계를 구분해 표시합니다. 실제 파일 업로드 속도는 파일 크기, 회선과 위챗 서버 처리에 따라 달라집니다.

전송 검증은 `WECHAT_LIVE_MESSAGE_WATCH=1 bash Tests/run-macos.sh Tests/macOS/SendPerformance.swift`, 기존 언어·인증·스크롤 검증은 `bash Tests/run-macos.sh`로 실행합니다. 테스트는 가상 응답을 사용하며 실제 계정에 메시지를 보내지 않습니다.

macOS v0.2.14에서는 위챗 엔진에 메시지 요청이 등록되면 입력창과 번역 미리보기를 비우고, 위챗 수락 여부를 계속 확인합니다. 응답이 시간 초과되면 기존 전송 기록을 조회합니다. 전송 실패 시 초안을 복원하며, 다른 메시지를 작성 중이면 이전 초안을 따로 복원할 수 있습니다.
