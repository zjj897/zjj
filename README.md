# T2CAN iOS 控制 App

原生 SwiftUI 应用，通过 BLE 连接 T2CAN（Nordic UART 服务）控制方向盘加热与后排座椅加热。

- 源码：`T2CAN-iOS/`
- Xcode 工程：`T2CAN-iOS.xcodeproj`
- 云端编译：GitHub Actions（`.github/workflows/build-ipa.yml`）或 Codemagic（`codemagic.yaml`）
- 产物：未签名 IPA，用 Sideloadly 以免费 Apple ID 签名安装
