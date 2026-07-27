# Firebase 接入

当前版本默认使用内存仓库，便于无账号和无密钥时完整演示。接入生产
Firebase 时保留现有模型和页面，仅替换服务层的数据实现。

## 1. 创建并绑定项目

```bash
dart pub global activate flutterfire_cli
firebase login
flutterfire configure
```

为 Android、iOS、Web 选择同一个 Firebase 项目。命令会生成
`lib/firebase_options.dart` 以及对应平台配置文件。

## 2. 启用产品

- Authentication：手机号登录；微信登录使用自定义令牌。
- Firestore：门店、座位、预约、会话、游戏、商品、订单和战绩。
- Cloud Functions：签到、订单扣库存、桌游借还、结算和第三方同步。

部署仓库内规则和索引：

```bash
firebase deploy --only firestore:rules,firestore:indexes
```

## 3. 自定义权限声明

管理账号通过 Firebase Admin SDK 写入 Custom Claims：

```json
{
  "role": "staff",
  "storeIds": ["store-1"]
}
```

连锁管理员使用 `role: "admin"`。客户端显示权限只改善体验，真正权限由
`firestore.rules` 强制执行。

## 4. 必须放入 Cloud Functions 的事务

以下操作不能只依赖客户端写入：

1. 预约：事务检查同一座位的时间重叠。
2. 下单：按商品主数据重算价格，并在同一事务中扣库存。
3. 借还：校验有效消费会话，并原子更新游戏库存和借用记录。
4. 结算：由服务端时间计算费用，客户端只展示预估值。
5. BGG/集石同步：令牌保存在服务端 Secret Manager，不写入用户文档。

## 5. 第三方平台

BGG 使用 XML API2。公开集合请求可能先返回 `202`，当前客户端适配器已
实现延迟重试。生产环境应从 Cloud Functions 代理请求、缓存结果并遵守
BGG 的限流与署名要求。

集石同步需要平台提供的正式授权接口和应用凭据。获得凭据后在 Functions
中实现适配器，不应在 Flutter 包内保存密钥。
