import {Timestamp} from "firebase-admin/firestore";

import {hashCheckinCode} from "./domain";
import {auth, db} from "./firebase";

const now = Timestamp.now();

async function main(): Promise<void> {
  const batch = db.batch();
  const storeId = "store-1";

  batch.set(db.collection("stores").doc(storeId), {
    name: "桌游星球·静安店",
    address: "上海市静安区南京西路 1234 号",
    phone: "021-12345678",
    hours: "10:00 - 22:00",
    timezoneOffsetMinutes: 480,
    pricing: {
      entryFee: 30,
      hourlyFee: 20,
      includedMinutes: 120,
    },
    createdAt: now,
    updatedAt: now,
  });
  batch.set(db.collection("store_secrets").doc(storeId), {
    checkinCodeHash: hashCheckinCode(storeId, "8888"),
    updatedAt: now,
  });

  ["A1", "A2", "A3", "B1", "B2", "B3"].forEach((name, index) => {
    batch.set(db.collection("seats").doc(`${storeId}-seat-${index}`), {
      storeId,
      name,
      capacity: 4,
      status: "available",
      createdAt: now,
      updatedAt: now,
    });
  });

  const scoreScoring = {
    type: "score",
    label: "积分制",
    fields: [{key: "points", label: "得分", type: "number"}],
  };
  const winLossScoring = {
    type: "winloss",
    label: "胜负制",
    fields: [
      {
        key: "result",
        label: "结果",
        type: "select",
        options: ["胜利", "失败"],
      },
    ],
  };
  const games = [
    {
      id: "game-1",
      name: "卡坦岛",
      type: "策略",
      totalCount: 5,
      availableCount: 5,
      bggId: "13",
      description: "经典资源交易建设类桌游",
      minPlayers: 3,
      maxPlayers: 4,
      playTime: 90,
      complexity: 2.3,
      categories: ["strategy", "family"],
      mechanics: ["engine building", "negotiation"],
      scoringTypes: [scoreScoring],
    },
    {
      id: "game-2",
      name: "德国心脏病",
      type: "休闲",
      totalCount: 8,
      availableCount: 8,
      description: "快节奏反应类卡牌游戏",
      minPlayers: 2,
      maxPlayers: 6,
      playTime: 20,
      complexity: 1,
      categories: ["party", "family"],
      mechanics: ["reaction", "hand management"],
      scoringTypes: [winLossScoring],
    },
    {
      id: "game-3",
      name: "璀璨宝石",
      type: "策略",
      totalCount: 4,
      availableCount: 4,
      bggId: "148228",
      description: "收集宝石并发展贵族势力的轻策略游戏",
      minPlayers: 2,
      maxPlayers: 4,
      playTime: 45,
      complexity: 1.8,
      categories: ["strategy", "family"],
      mechanics: ["engine building", "set collection"],
      scoringTypes: [scoreScoring],
    },
  ];
  games.forEach(({id, ...game}) => {
    batch.set(db.collection("games").doc(id), {
      storeId,
      ...game,
      status: "available",
      createdAt: now,
      updatedAt: now,
    });
  });

  const products = [
    {id: "prod-1", name: "可乐", category: "饮料", price: 8, stock: 30},
    {id: "prod-2", name: "雪碧", category: "饮料", price: 8, stock: 30},
    {id: "prod-3", name: "薯片", category: "零食", price: 15, stock: 20},
    {id: "prod-4", name: "爆米花", category: "零食", price: 20, stock: 15},
  ];
  products.forEach(({id, ...product}) => {
    batch.set(db.collection("products").doc(id), {
      storeId,
      ...product,
      status: "available",
      createdAt: now,
      updatedAt: now,
    });
  });
  await batch.commit();

  const phoneNumber = "+8613800000001";
  let adminUser;
  try {
    adminUser = await auth.getUserByPhoneNumber(phoneNumber);
  } catch (error) {
    if ((error as {code?: string}).code !== "auth/user-not-found") {
      throw error;
    }
    adminUser = await auth.createUser({
      uid: "demo-admin",
      phoneNumber,
      displayName: "演示管理员",
    });
  }
  await auth.setCustomUserClaims(adminUser.uid, {
    role: "admin",
    storeIds: [storeId],
  });
  await db.collection("users").doc(adminUser.uid).set(
    {
      phone: phoneNumber,
      name: "演示管理员",
      memberLevel: "normal",
      role: "admin",
      linkedAccounts: null,
      createdAt: now,
      updatedAt: now,
    },
    {merge: true},
  );
}

main()
  .then(() => {
    process.stdout.write("Firebase emulator seed completed.\n");
  })
  .catch((error: unknown) => {
    process.stderr.write(`${String(error)}\n`);
    process.exitCode = 1;
  });
