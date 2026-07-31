import {Timestamp} from "firebase-admin/firestore";
import {onCall} from "firebase-functions/v2/https";

import {db} from "./firebase";
import {
  asRecord,
  asString,
  region,
  requireStoreStaff,
} from "./shared";

export const getStoreStats = onCall({region}, async (request) => {
  const input = asRecord(request.data);
  const storeId = asString(input.storeId, "门店");
  requireStoreStaff(request, storeId);

  const storeSnapshot = await db.collection("stores").doc(storeId).get();
  const rawOffset = storeSnapshot.data()?.timezoneOffsetMinutes;
  const timezoneOffsetMinutes =
    typeof rawOffset === "number" &&
    Number.isInteger(rawOffset) &&
    rawOffset >= -12 * 60 &&
    rawOffset <= 14 * 60
      ? rawOffset
      : 8 * 60;
  const timezoneOffsetMs = timezoneOffsetMinutes * 60_000;
  const now = new Date();
  const localNow = new Date(now.getTime() + timezoneOffsetMs);
  const today = new Date(
    Date.UTC(
      localNow.getUTCFullYear(),
      localNow.getUTCMonth(),
      localNow.getUTCDate(),
    ),
  );
  const sevenDayStart = new Date(today);
  sevenDayStart.setUTCDate(sevenDayStart.getUTCDate() - 6);
  const from = Timestamp.fromMillis(
    sevenDayStart.getTime() - timezoneOffsetMs,
  );

  const [sessions, orders, borrows, games] = await Promise.all([
    db
      .collection("sessions")
      .where("storeId", "==", storeId)
      .where("startTime", ">=", from)
      .get(),
    db
      .collection("orders")
      .where("storeId", "==", storeId)
      .where("createdAt", ">=", from)
      .get(),
    db
      .collection("game_borrows")
      .where("storeId", "==", storeId)
      .where("borrowTime", ">=", from)
      .get(),
    db.collection("games").where("storeId", "==", storeId).get(),
  ]);

  const dailyAmounts = new Map<string, number>();
  for (let offset = 0; offset < 7; offset += 1) {
    const date = new Date(sevenDayStart);
    date.setUTCDate(date.getUTCDate() + offset);
    dailyAmounts.set(dayKey(date), 0);
  }

  let visitors = 0;
  const todayKey = dayKey(today);
  sessions.docs.forEach((document) => {
    const session = document.data();
    const key = dayKey(
      (session.startTime as Timestamp).toDate(),
      timezoneOffsetMinutes,
    );
    if (key === todayKey) {
      visitors += session.people as number;
    }
    if (session.status === "completed") {
      dailyAmounts.set(
        key,
        (dailyAmounts.get(key) ?? 0) + (session.fee as number),
      );
    }
  });

  let orderCount = 0;
  orders.docs.forEach((document) => {
    const order = document.data();
    if (order.status === "cancelled") return;
    const key = dayKey(
      (order.createdAt as Timestamp).toDate(),
      timezoneOffsetMinutes,
    );
    if (key === todayKey) orderCount += 1;
    dailyAmounts.set(
      key,
      (dailyAmounts.get(key) ?? 0) + (order.totalPrice as number),
    );
  });

  let borrowCount = 0;
  const borrowCounts = new Map<string, number>();
  borrows.docs.forEach((document) => {
    const borrow = document.data();
    const key = dayKey(
      (borrow.borrowTime as Timestamp).toDate(),
      timezoneOffsetMinutes,
    );
    if (key === todayKey) borrowCount += 1;
    const gameId = borrow.gameId as string;
    borrowCounts.set(gameId, (borrowCounts.get(gameId) ?? 0) + 1);
  });

  const gameNames = new Map(
    games.docs.map((document) => [
      document.id,
      document.data().name as string,
    ]),
  );
  const popularGames = [...borrowCounts.entries()]
    .map(([gameId, count]) => ({
      name: gameNames.get(gameId) ?? "未知桌游",
      count,
    }))
    .sort((left, right) => right.count - left.count)
    .slice(0, 5);
  const dailyRevenue = [...dailyAmounts.entries()].map(([date, amount]) => ({
    date: `${date}T00:00:00.000Z`,
    amount: Math.round(amount * 100) / 100,
  }));

  return {
    revenue: dailyRevenue.at(-1)?.amount ?? 0,
    visitors,
    orderCount,
    borrowCount,
    dailyRevenue,
    popularGames,
  };
});

function dayKey(date: Date, timezoneOffsetMinutes = 0): string {
  return new Date(date.getTime() + timezoneOffsetMinutes * 60_000)
    .toISOString()
    .slice(0, 10);
}
