# BoardGameManager

面向桌游连锁门店的 Flutter 顾客端与管理端应用。当前版本提供可独立运行
的内存后端，业务服务边界可替换为 Firebase。

## 已完成

### 顾客端

- 手机号、微信和游客登录入口
- 多门店浏览、座位状态、预约座位和时段冲突校验
- 到店签到、预约识别、按人头实时计费和结算
- 门店商品点单、服务端价格复核和库存扣减
- 桌游库存搜索、详情、借用、归还
- 基于人数、类型、时长、经验和玩法偏好的库存推荐
- BGG XML API2 详情、搜索和个人收藏同步适配
- 积分制、胜负制、身份制动态战绩表单与个人历史
- BGG、集石账号绑定信息

### 管理端

- 连锁门店切换、座位状态和在场顾客
- 订单待处理、制作中、已完成流转
- 游戏库存新增、编辑、入库、报损、下架和低库存预警
- 基于实际会话、订单和借用记录的营收、客流和热门游戏统计
- 顾客与管理角色边界

## 运行

```bash
flutter pub get
flutter run
```

Web 调试：

```bash
flutter run -d chrome --web-port 8080
```

演示签到码为 `8888`。演示数据包含两家门店、座位、桌游、商品、会话和
订单，重启应用后恢复初始状态。

## 验证

```bash
flutter analyze
flutter test
flutter build web --release
```

测试覆盖计费、预约冲突、下单扣库存、桌游借还、推荐排序、战绩保存和
应用启动。

## 数据接入

当前运行时默认使用 `DemoRepository`，不依赖外部密钥。Firebase 安全规则、
复合索引和生产接入步骤已放在：

- `firestore.rules`
- `firestore.indexes.json`
- `docs/FIREBASE_SETUP.md`

完成 Firebase、微信开放平台和集石平台项目配置后，再将 `AuthService`、
`StoreService`、`OrderService`、`GameService` 的存储实现替换为云端仓库。
