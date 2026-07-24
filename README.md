# 桌游店 (boardgame_shop)

Flutter 跨平台桌游店用户端 + 管理端应用。

## 功能

**顾客端**：门店浏览、预约座位、到店签到、实时计费、游戏库借还、桌游推荐问卷、个人中心

**管理端**：座位管理、在场顾客、订单处理、游戏管理、库存预警

## 运行

```bash
cd boardgame_shop
flutter pub get
flutter run -d chrome --web-port=8080
```

浏览器打开终端里打印的地址（或 `http://127.0.0.1:8080/`）。

## 一打开就提示「missing or invalid authentication code」

当前工程**已去掉 Firebase**，若仍一打开就报错，多半是**浏览器还在跑旧版 Flutter Web**（旧缓存 / Service Worker 里还带着 Firebase）。

按顺序试：

1. **完全关掉**该端口的 `flutter run`（终端里按 `q`），再执行一次 `flutter clean && flutter pub get && flutter run -d chrome`
2. 用 **Chrome 无痕窗口** 打开同一地址
3. 在 Chrome 里：`F12` → **Application** → **Storage** → **Clear site data**（勾选全部后清除）
4. 项目已在 `web/index.html` 里对 `localhost` / `127.0.0.1` **自动注销 Service Worker 并清空 Cache Storage**，保存后重新 `flutter run` 再试

若错误出现在 **Cursor 内置 Simple Browser** 而非系统 Chrome，请改用 **系统 Chrome** 打开同一 URL。

## 演示模式

应用使用**内存演示数据**（不连网后端）：

- 演示签到码：`8888`
- 含 2 家门店、座位、游戏、订单等示例数据

## 接入 Firebase（可选）

1. 在 [Firebase Console](https://console.firebase.google.com) 创建项目
2. 取消注释 `pubspec.yaml` 中的 `firebase_core` / `firebase_auth` / `cloud_firestore`
3. 运行 `flutterfire configure` 生成 `lib/firebase_options.dart`
4. 在 `main.dart` 中调用 `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` 并恢复各 `*Service` 中的云端逻辑
