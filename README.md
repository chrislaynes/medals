# Offline Chat

A fully on-device AI chatbot for iPhone and iPad. After a one-time model
download, every token is generated locally — no network, no telemetry,
no API keys.

- **Engine:** [MLX Swift](https://github.com/ml-explore/mlx-swift) via
  [`mlx-swift-examples`](https://github.com/ml-explore/mlx-swift-examples)
- **Model:** [`mlx-community/Llama-3.2-1B-Instruct-4bit`](https://huggingface.co/mlx-community/Llama-3.2-1B-Instruct-4bit) (~700 MB)
- **UI:** SwiftUI + SwiftData (multi-conversation, streaming tokens)
- **Min iOS:** 17.0
- **Architecture:** Apple Silicon iPhone / iPad only (iPhone 12 or newer recommended)

## Getting started

### Prerequisites

- Xcode 15.4+
- An Apple Developer account (the increased-memory entitlement requires signing)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) to generate the project

```bash
brew install xcodegen
```

### Generate and open the project

```bash
xcodegen generate
open OfflineChat.xcodeproj
```

### Configure signing

1. Select the `OfflineChat` target.
2. In **Signing & Capabilities**, pick your team.
3. Change the bundle identifier from `com.example.OfflineChat` to something
   unique to your team (e.g. `com.yourname.OfflineChat`). The
   `com.apple.developer.kernel.increased-memory-limit` entitlement is
   provisioned automatically for free developer accounts.

### Run

Build to a physical device (iPhone / iPad with Apple Silicon, iOS 17+).
The Simulator will run but is much slower and lacks the increased-memory
entitlement.

On first launch the app downloads the model from Hugging Face (~700 MB).
After that, airplane mode works fine.

## How it works

```
SwiftUI views ──► ChatViewModel ──► LLMService
                       │                 │
                       ▼                 ▼
                  SwiftData         MLX Swift
                  (chats)           (inference)
```

- `LLMService` owns a single `ModelContainer` from `MLXLMCommon`.
  Generation is exposed as an `AsyncThrowingStream<String, Error>` that
  yields the decoded text on every token so the UI can update mid-stream.
- `ChatViewModel` builds the prompt from the conversation's stored
  messages plus the user's configurable system prompt, then writes the
  final assistant turn back to SwiftData.
- `Conversation` and `ChatMessage` are `@Model` types with a cascading
  one-to-many relationship.

## Customising the model

Edit `OfflineChat/Services/LLMService.swift`:

```swift
let configuration = ModelConfiguration(
    id: "mlx-community/Llama-3.2-3B-Instruct-4bit" // ~2 GB
)
```

Any 4-bit quantised model published under `mlx-community` on Hugging
Face works. Larger models give better answers but use more memory and
energy; on a 6 GB iPhone, expect to stay at or below 3 B parameters.

## Privacy

The app makes exactly one outbound request per model: the initial
download from `huggingface.co`. After that, all inference, storage, and
state stays on the device. There is no analytics SDK and no remote
config.

## File layout

```
OfflineChat/
├── OfflineChatApp.swift       # @main, SwiftData container, LLMService env
├── Models/                    # SwiftData entities
├── Services/                  # LLM wrapper, settings store
├── ViewModels/                # ChatViewModel
├── Views/                     # SwiftUI screens & components
├── Assets.xcassets/
├── Info.plist
└── OfflineChat.entitlements   # increased-memory-limit
```
