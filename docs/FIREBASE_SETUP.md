# Firebase 接入与部署

应用有三种运行路径：

- 演示模式：默认值，使用 `DemoRepository`，无需网络和账号。
- 模拟器模式：使用本地 Auth、Firestore 和 Functions，适合完整联调。
- 生产模式：绑定真实 Firebase 项目并部署规则、索引和函数。

## 1. 环境要求

- Flutter stable
- Node.js 22
- Java 21，用于 Firestore Emulator

Functions 依赖已锁定：

```bash
cd functions
npm ci
```

使用 `nvm` 时可以在 `functions` 目录执行 `nvm use`，项目内的 `.nvmrc`
会选择 Node.js 22。

## 2. 本地模拟器

在第一个终端启动服务：

```bash
cd functions
npm run serve
```

Firebase Emulator UI 位于 `http://127.0.0.1:4000`，Firestore、Auth 和
Functions 端口分别为 `8080`、`9099` 和 `5001`。

在第二个终端写入门店、座位、游戏、商品和管理员数据：

```bash
cd functions
npm run seed:emulator
```

在第三个终端启动 Flutter Web：

```bash
flutter run -d chrome \
  --dart-define=APP_BACKEND=firebase \
  --dart-define=USE_FIREBASE_EMULATORS=true
```

模拟器模式使用项目 ID `demo-boardgame-shop`，不需要 API Key，也不会误连
生产服务。顾客端可以使用游客登录。种子管理员手机号为 `13800000001`，
Auth Emulator 不发送真实短信，验证码会显示在模拟器终端和 Emulator UI。

真机调试时，`127.0.0.1` 指向手机自身，需要改为开发机局域网地址：

```bash
flutter run \
  --dart-define=APP_BACKEND=firebase \
  --dart-define=USE_FIREBASE_EMULATORS=true \
  --dart-define=FIREBASE_EMULATOR_HOST=192.168.1.10
```

Android Emulator 通常可使用 `10.0.2.2`。iOS Simulator 通常可继续使用
`127.0.0.1`。

## 3. 本地测试

Functions 领域逻辑测试：

```bash
cd functions
npm test
```

Firestore Rules 测试会自动启动并关闭 Firestore Emulator：

```bash
cd functions
npm run test:rules
```

完整模拟器集成测试会启动 Auth、Firestore 和 Functions，验证服务端签到码
以及同一座位的并发预约保护：

```bash
cd functions
npm run test:emulator
```

规则测试验证以下边界：

1. 未登录用户不能读取门店数据。
2. 客户端不能直接创建预约、会话、订单和借用记录。
3. 顾客不能把自己提升为管理员，也不能保存第三方令牌。
4. 管理员库存更新必须保持有效数量范围。
5. 游戏记录只能由所有者读写。
6. 签到码哈希不能被任何客户端读取。

## 4. 生产项目绑定

先创建 Firebase 项目，启用 Authentication、Firestore 和 Cloud Functions。
手机号登录需要在 Authentication 中启用 Phone Provider。Functions 和对外
网络请求通常需要开通计费方案。

安装并登录工具：

```bash
npm install --global firebase-tools
dart pub global activate flutterfire_cli
firebase login
```

在项目根目录绑定 Android、iOS 和 Web 应用：

```bash
flutterfire configure
```

该命令会用真实项目参数更新 `lib/firebase_options.dart`，并生成 Android 与
iOS 所需的平台配置。生产运行不设置 `USE_FIREBASE_EMULATORS`：

```bash
flutter run \
  --dart-define=APP_BACKEND=firebase
```

## 5. 权限配置

管理权限来自 Firebase Auth Custom Claims，不信任客户端文档里的 `role`。
门店员工示例：

```json
{
  "role": "staff",
  "storeIds": ["store-1"]
}
```

连锁管理员使用：

```json
{
  "role": "admin"
}
```

Custom Claims 必须通过可信的 Admin SDK 环境设置，例如受控管理脚本或
Google Cloud Shell。修改后用户需要重新登录或刷新 ID Token。

Firestore 门店文档中的计费配置格式：

```json
{
  "timezoneOffsetMinutes": 480,
  "pricing": {
    "entryFee": 30,
    "hourlyFee": 20,
    "includedMinutes": 120
  }
}
```

结算金额由 Cloud Functions 根据服务端时间和该配置计算，客户端传入的金额
只用于界面预估。

签到码不保存在门店公开文档中。`checkIn` 函数会读取客户端不可访问的
`store_secrets/{storeId}` 哈希，`setStoreCheckinCode` 函数仅允许该门店
员工或连锁管理员更新签到码。模拟器种子数据使用 `8888`。

## 6. 微信与 BGG

微信登录函数需要 Secret Manager 中的应用凭据：

```bash
firebase functions:secrets:set WECHAT_APP_ID
firebase functions:secrets:set WECHAT_APP_SECRET
```

Flutter 端还需要接入微信开放平台移动 SDK，取得一次性授权码后调用
`signInWithWechat`。不能把 App Secret 放入客户端。

BGG 使用 XML API2。客户端在生产 Firebase 模式下通过 `fetchBggXml` 函数
请求，函数会校验参数并缓存结果，避免浏览器 CORS 和重复请求。

集石同步需要集石提供正式授权接口和应用凭据。当前模型与账号绑定入口已
预留，获得正式接口后应在 Functions 中实现，不应把访问令牌写入用户文档。

## 7. 部署

先执行完整验证：

```bash
flutter analyze
flutter test

cd functions
npm test
npm run test:rules
npm run test:emulator
cd ..
```

部署 Firestore Rules、索引和 Functions：

```bash
firebase deploy \
  --only firestore:rules,firestore:indexes,functions
```

部署目标应在 Firebase CLI 当前项目或 `--project <project-id>` 中明确指定。
部署后使用普通顾客账号和管理员账号分别验证预约、下单、借还、结算和库存
更新，确认权限拒绝与业务成功路径都符合预期。
