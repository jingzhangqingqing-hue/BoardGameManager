# BoardGameManager

面向桌游连锁门店的 Flutter 顾客端与管理端应用。项目同时支持无需账号的
演示后端，以及 Firebase Auth、Firestore、Cloud Functions 组成的云端后端。

## 已实现

### 顾客端

- 手机号验证码、微信适配入口和游客登录
- 多门店浏览、座位预约、预约冲突校验和到店签到
- 按人头计费，前 2 小时固定费用，超时按分钟折算小时费
- 商品点单、服务端价格复核和库存扣减
- 桌游搜索、详情、借用、归还和库存状态
- 按人数、类型、时长、经验和玩法偏好生成库存推荐
- BGG XML API2 查询、缓存和个人收藏同步适配
- 积分制、胜负制、身份制战绩表单与个人游戏历史
- BGG、集石账号绑定资料

### 管理端

- 连锁门店切换、座位状态和在场顾客
- 订单待处理、制作中、已完成流转
- 游戏新增、编辑、入库、报损、下架和低库存预警
- 营收、客流和热门游戏统计
- 基于 Firebase Custom Claims 与 Firestore Rules 的权限边界

### 云端

- Firestore 数据仓库与复合索引
- 预约、签到、下单、借还、结算和报损事务函数
- 服务端签到码哈希校验与同座位并发保护
- 微信自定义令牌登录函数
- BGG 服务端代理与缓存
- Firestore 安全规则和模拟器测试

## 快速运行

Flutter 默认使用内存演示数据，不需要 Firebase 项目：

```bash
flutter pub get
flutter run
```

Web 调试：

```bash
flutter run -d chrome
```

演示签到码是 `8888`。演示数据包含两家门店、座位、桌游、商品、会话和
订单，重启应用后恢复初始状态。

## Firebase 模式

仓库已绑定 Firebase 项目 `boardgame-9ae8a`，并包含 Web、Android、iOS
客户端配置。连接真实项目运行：

```bash
flutter run -d chrome \
  --dart-define=APP_BACKEND=firebase
```

当前云端已经启用匿名登录、手机号登录和 `asia-east1` Firestore，安全规则、
索引及测试门店数据也已部署。Cloud Functions 需要先将项目升级到 Blaze
方案；升级前，预约、签到、点单、借还和结算等服务端事务不可在真实项目中
执行，但仍可在本地模拟器完整联调。

本地模拟器不需要真实 Firebase 密钥：

```bash
cd functions
npm ci
npm run serve
```

模拟器启动后，在另一个终端初始化门店和管理员数据：

```bash
cd functions
npm run seed:emulator
```

再启动 Flutter：

```bash
flutter run -d chrome \
  --dart-define=APP_BACKEND=firebase \
  --dart-define=USE_FIREBASE_EMULATORS=true
```

完整的环境要求、生产项目绑定、密钥配置和部署步骤见
[Firebase 接入文档](docs/FIREBASE_SETUP.md)。

## 验证

```bash
flutter analyze
flutter test
flutter build web --release

cd functions
npm test
npm run test:rules
npm run test:emulator
```

测试覆盖计费、预约冲突、下单扣库存、桌游借还、推荐排序、战绩保存、
Cloud Functions 计费逻辑、Firestore 权限、签到码校验、并发预约和应用启动。

## 关键目录

```text
lib/data/          Demo 与 Firestore 数据仓库
lib/services/      认证、业务服务、Firebase 与 BGG 接入
lib/providers/     Flutter 状态管理
lib/screens/       顾客端与管理端页面
functions/src/     Cloud Functions 与模拟器种子
test/              Flutter 单元和组件测试
```

生产上线前仍需完成 Blaze 方案授权和 Functions 部署，并提供微信开放平台
凭据及集石正式授权接口。任何第三方密钥都不应写入 Flutter 客户端或提交到
Git。
