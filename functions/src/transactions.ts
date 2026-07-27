import {FieldValue, Timestamp} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";

import {
  calculateSessionFee,
  hashCheckinCode,
  intervalsOverlap,
} from "./domain";
import {db} from "./firebase";
import {
  asDate,
  asPositiveInteger,
  asRecord,
  asString,
  isStoreStaff,
  region,
  requireAuth,
  requireStoreStaff,
  serialize,
  withId,
} from "./shared";

const callableOptions = {region};
const activeBookingStatuses = ["pending", "confirmed"];

export const reserveSeat = onCall(callableOptions, async (request) => {
  const auth = requireAuth(request);
  const input = asRecord(request.data);
  const storeId = asString(input.storeId, "门店");
  const seatId = asString(input.seatId, "座位");
  const startAt = asDate(input.startAt, "开始时间");
  const endAt = asDate(input.endAt, "结束时间");
  const time = asString(input.time, "预约时段");
  const people = asPositiveInteger(input.people, "人数", 100);
  const durationMinutes = asPositiveInteger(
    input.durationMinutes,
    "预约时长",
    24 * 60,
  );

  if (startAt <= new Date() || endAt <= startAt) {
    throw new HttpsError("invalid-argument", "预约时间不正确");
  }
  const requestedDuration = (endAt.getTime() - startAt.getTime()) / 60_000;
  if (Math.abs(requestedDuration - durationMinutes) > 1) {
    throw new HttpsError("invalid-argument", "预约时长与结束时间不一致");
  }

  const seatRef = db.collection("seats").doc(seatId);
  const bookingRef = db.collection("bookings").doc();
  const result = await db.runTransaction(async (transaction) => {
    const seatSnapshot = await transaction.get(seatRef);
    const seat = seatSnapshot.data();
    if (!seat || seat.storeId !== storeId) {
      throw new HttpsError("not-found", "座位不存在");
    }
    if ((seat.capacity as number) < people) {
      throw new HttpsError(
        "failed-precondition",
        `该座位最多容纳 ${seat.capacity as number} 人`,
      );
    }

    const conflictsSnapshot = await transaction.get(
      db
        .collection("bookings")
        .where("seatId", "==", seatId)
        .where("status", "in", activeBookingStatuses),
    );
    const hasConflict = conflictsSnapshot.docs.some((document) => {
      const booking = document.data();
      const existingStart = (booking.startAt as Timestamp).toDate();
      const existingEnd = (booking.endAt as Timestamp).toDate();
      return intervalsOverlap(startAt, endAt, existingStart, existingEnd);
    });
    if (hasConflict) {
      throw new HttpsError(
        "already-exists",
        "该座位在所选时段已被预约",
      );
    }

    const payload = {
      userId: auth.uid,
      storeId,
      seatId,
      date: Timestamp.fromDate(startAt),
      startAt: Timestamp.fromDate(startAt),
      endAt: Timestamp.fromDate(endAt),
      time,
      people,
      durationMinutes,
      status: "pending",
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    };
    // Updating the seat serializes concurrent reservations for the same seat.
    transaction.update(seatRef, {
      bookingRevision: FieldValue.increment(1),
      updatedAt: FieldValue.serverTimestamp(),
    });
    transaction.create(bookingRef, payload);
    return {id: bookingRef.id, ...payload};
  });

  return {booking: serialize(result)};
});

export const checkIn = onCall(callableOptions, async (request) => {
  const auth = requireAuth(request);
  const input = asRecord(request.data);
  const storeId = asString(input.storeId, "门店");
  const seatId = asString(input.seatId, "座位");
  const checkinCode = asString(input.checkinCode, "签到码");
  const people = asPositiveInteger(input.people, "人数", 100);
  if (checkinCode.length > 128) {
    throw new HttpsError("invalid-argument", "签到码格式不正确");
  }
  const now = Timestamp.now();
  const seatRef = db.collection("seats").doc(seatId);
  const secretRef = db.collection("store_secrets").doc(storeId);
  const sessionRef = db.collection("sessions").doc();

  const result = await db.runTransaction(async (transaction) => {
    const seatSnapshot = await transaction.get(seatRef);
    const secretSnapshot = await transaction.get(secretRef);
    const seat = seatSnapshot.data();
    if (!seat || seat.storeId !== storeId) {
      throw new HttpsError("not-found", "座位不存在");
    }
    if ((seat.capacity as number) < people) {
      throw new HttpsError(
        "failed-precondition",
        `该座位最多容纳 ${seat.capacity as number} 人`,
      );
    }
    if (seat.status === "occupied") {
      throw new HttpsError("already-exists", "该座位当前已被占用");
    }
    const expectedCodeHash = secretSnapshot.data()?.checkinCodeHash;
    if (typeof expectedCodeHash !== "string") {
      throw new HttpsError(
        "failed-precondition",
        "门店尚未配置签到码",
      );
    }
    if (hashCheckinCode(storeId, checkinCode) !== expectedCodeHash) {
      throw new HttpsError("permission-denied", "签到码错误");
    }

    const activeSessions = await transaction.get(
      db
        .collection("sessions")
        .where("userId", "==", auth.uid)
        .where("storeId", "==", storeId)
        .where("status", "==", "active"),
    );
    if (!activeSessions.empty) {
      throw new HttpsError(
        "already-exists",
        "您在本门店已有进行中的消费",
      );
    }

    const bookingSnapshot = await transaction.get(
      db
        .collection("bookings")
        .where("seatId", "==", seatId)
        .where("status", "in", activeBookingStatuses),
    );
    const currentTime = now.toMillis();
    const arrivalWindow = 60 * 60 * 1000;
    const currentBookings = bookingSnapshot.docs.filter((document) => {
      const booking = document.data();
      const start = (booking.startAt as Timestamp).toMillis();
      const end = (booking.endAt as Timestamp).toMillis();
      return currentTime >= start - arrivalWindow && currentTime <= end;
    });
    const ownBooking = currentBookings.find(
      (document) => document.data().userId === auth.uid,
    );
    const otherBooking = currentBookings.find(
      (document) => document.data().userId !== auth.uid,
    );
    if (otherBooking && !ownBooking) {
      throw new HttpsError("already-exists", "该座位已为其他顾客预留");
    }

    const payload = {
      userId: auth.uid,
      storeId,
      seatId,
      startTime: now,
      endTime: null,
      people,
      fee: 0,
      status: "active",
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    };
    transaction.create(sessionRef, payload);
    transaction.update(seatRef, {
      status: "occupied",
      updatedAt: FieldValue.serverTimestamp(),
    });
    if (ownBooking) {
      transaction.update(ownBooking.ref, {
        status: "checked_in",
        updatedAt: FieldValue.serverTimestamp(),
      });
    }
    return {id: sessionRef.id, ...payload};
  });

  return {session: serialize(result)};
});

export const createOrder = onCall(callableOptions, async (request) => {
  const auth = requireAuth(request);
  const input = asRecord(request.data);
  const storeId = asString(input.storeId, "门店");
  const sessionId = asString(input.sessionId, "消费会话");
  if (!Array.isArray(input.items) || input.items.length === 0) {
    throw new HttpsError("invalid-argument", "请先选择商品");
  }

  const quantities = new Map<string, number>();
  for (const rawItem of input.items) {
    const item = asRecord(rawItem, "订单商品");
    const productId = asString(item.productId, "商品");
    const quantity = asPositiveInteger(item.quantity, "商品数量", 100);
    quantities.set(productId, (quantities.get(productId) ?? 0) + quantity);
  }

  const sessionRef = db.collection("sessions").doc(sessionId);
  const productRefs = [...quantities.keys()].map((id) =>
    db.collection("products").doc(id),
  );
  const orderRef = db.collection("orders").doc();

  const result = await db.runTransaction(async (transaction) => {
    const sessionSnapshot = await transaction.get(sessionRef);
    const session = sessionSnapshot.data();
    if (
      !session ||
      session.userId !== auth.uid ||
      session.storeId !== storeId ||
      session.status !== "active"
    ) {
      throw new HttpsError(
        "failed-precondition",
        "请先在该门店签到",
      );
    }

    const productSnapshots = await transaction.getAll(...productRefs);
    let totalPrice = 0;
    const items = productSnapshots.map((snapshot) => {
      const product = snapshot.data();
      const quantity = quantities.get(snapshot.id) ?? 0;
      if (
        !product ||
        product.storeId !== storeId ||
        product.status !== "available"
      ) {
        throw new HttpsError("not-found", "部分商品已下架");
      }
      if ((product.stock as number) < quantity) {
        throw new HttpsError(
          "resource-exhausted",
          `商品“${product.name as string}”库存不足`,
        );
      }
      const price = product.price as number;
      totalPrice += price * quantity;
      return {
        productId: snapshot.id,
        name: product.name as string,
        quantity,
        price,
      };
    });

    productSnapshots.forEach((snapshot) => {
      const quantity = quantities.get(snapshot.id) ?? 0;
      transaction.update(snapshot.ref, {
        stock: FieldValue.increment(-quantity),
        updatedAt: FieldValue.serverTimestamp(),
      });
    });
    transaction.update(sessionRef, {
      activityRevision: FieldValue.increment(1),
      updatedAt: FieldValue.serverTimestamp(),
    });
    const payload = {
      userId: auth.uid,
      sessionId,
      storeId,
      items,
      totalPrice: Math.round(totalPrice * 100) / 100,
      status: "pending",
      createdAt: Timestamp.now(),
      updatedAt: FieldValue.serverTimestamp(),
    };
    transaction.create(orderRef, payload);
    return {id: orderRef.id, ...payload};
  });

  return {order: serialize(result)};
});

export const borrowGame = onCall(callableOptions, async (request) => {
  const auth = requireAuth(request);
  const input = asRecord(request.data);
  const gameId = asString(input.gameId, "桌游");
  const sessionId = asString(input.sessionId, "消费会话");
  const gameRef = db.collection("games").doc(gameId);
  const sessionRef = db.collection("sessions").doc(sessionId);
  const borrowRef = db.collection("game_borrows").doc();

  const result = await db.runTransaction(async (transaction) => {
    const gameSnapshot = await transaction.get(gameRef);
    const sessionSnapshot = await transaction.get(sessionRef);
    const game = gameSnapshot.data();
    const session = sessionSnapshot.data();
    if (!game) {
      throw new HttpsError("not-found", "桌游不存在");
    }
    if (game.status !== "available" || (game.availableCount as number) <= 0) {
      throw new HttpsError(
        "resource-exhausted",
        `《${game.name as string}》当前没有可借库存`,
      );
    }
    if (
      !session ||
      session.userId !== auth.uid ||
      session.storeId !== game.storeId ||
      session.status !== "active"
    ) {
      throw new HttpsError(
        "failed-precondition",
        "请先在该门店签到",
      );
    }

    const duplicateSnapshot = await transaction.get(
      db
        .collection("game_borrows")
        .where("userId", "==", auth.uid)
        .where("sessionId", "==", sessionId)
        .where("gameId", "==", gameId)
        .where("status", "==", "borrowed"),
    );
    if (!duplicateSnapshot.empty) {
      throw new HttpsError("already-exists", "本局已借用该游戏");
    }

    const payload = {
      userId: auth.uid,
      storeId: game.storeId as string,
      gameId,
      gameName: game.name as string,
      sessionId,
      borrowTime: Timestamp.now(),
      returnTime: null,
      status: "borrowed",
      createdAt: FieldValue.serverTimestamp(),
    };
    transaction.update(gameRef, {
      availableCount: FieldValue.increment(-1),
      updatedAt: FieldValue.serverTimestamp(),
    });
    transaction.update(sessionRef, {
      activityRevision: FieldValue.increment(1),
      updatedAt: FieldValue.serverTimestamp(),
    });
    transaction.create(borrowRef, payload);
    return {id: borrowRef.id, ...payload};
  });

  return {borrow: serialize(result)};
});

export const returnGame = onCall(callableOptions, async (request) => {
  const auth = requireAuth(request);
  const input = asRecord(request.data);
  const borrowId = asString(input.borrowId, "借用记录");
  const borrowRef = db.collection("game_borrows").doc(borrowId);

  const result = await db.runTransaction(async (transaction) => {
    const borrowSnapshot = await transaction.get(borrowRef);
    const borrow = borrowSnapshot.data();
    if (!borrow) {
      throw new HttpsError("not-found", "借用记录不存在");
    }
    if (
      borrow.userId !== auth.uid &&
      !isStoreStaff(auth.token, borrow.storeId as string)
    ) {
      throw new HttpsError("permission-denied", "不能归还其他用户的游戏");
    }
    if (borrow.status !== "borrowed") {
      return withId(borrowSnapshot.id, borrow);
    }

    const gameRef = db.collection("games").doc(borrow.gameId as string);
    const gameSnapshot = await transaction.get(gameRef);
    const game = gameSnapshot.data();
    if (!game) {
      throw new HttpsError("not-found", "桌游不存在");
    }
    const availableCount = Math.min(
      game.totalCount as number,
      (game.availableCount as number) + 1,
    );
    const returnTime = Timestamp.now();
    transaction.update(gameRef, {
      availableCount,
      updatedAt: FieldValue.serverTimestamp(),
    });
    transaction.update(borrowRef, {
      returnTime,
      status: "returned",
      updatedAt: FieldValue.serverTimestamp(),
    });
    return {
      id: borrowSnapshot.id,
      ...borrow,
      returnTime,
      status: "returned",
    };
  });

  return {borrow: serialize(result)};
});

export const closeSession = onCall(callableOptions, async (request) => {
  const auth = requireAuth(request);
  const input = asRecord(request.data);
  const sessionId = asString(input.sessionId, "消费会话");
  const sessionRef = db.collection("sessions").doc(sessionId);

  const result = await db.runTransaction(async (transaction) => {
    const sessionSnapshot = await transaction.get(sessionRef);
    const session = sessionSnapshot.data();
    if (!session) {
      throw new HttpsError("not-found", "消费会话不存在");
    }
    if (
      session.userId !== auth.uid &&
      !isStoreStaff(auth.token, session.storeId as string)
    ) {
      throw new HttpsError("permission-denied", "不能结算其他用户的会话");
    }
    if (session.status !== "active") {
      return withId(sessionSnapshot.id, session);
    }

    const storeRef = db.collection("stores").doc(session.storeId as string);
    const storeSnapshot = await transaction.get(storeRef);
    const activeBorrows = await transaction.get(
      db
        .collection("game_borrows")
        .where("sessionId", "==", sessionId)
        .where("status", "==", "borrowed"),
    );
    if (!activeBorrows.empty) {
      throw new HttpsError(
        "failed-precondition",
        "请先归还本局借用的所有桌游",
      );
    }

    const store = storeSnapshot.data() ?? {};
    const pricing =
      typeof store.pricing === "object" && store.pricing !== null
        ? (store.pricing as Record<string, unknown>)
        : {};
    const entryFee =
      typeof pricing.entryFee === "number" ? pricing.entryFee : 30;
    const hourlyFee =
      typeof pricing.hourlyFee === "number" ? pricing.hourlyFee : 20;
    const includedMinutes =
      typeof pricing.includedMinutes === "number"
        ? pricing.includedMinutes
        : 120;
    const endTime = Timestamp.now();
    const fee = calculateSessionFee(
      (session.startTime as Timestamp).toDate(),
      endTime.toDate(),
      session.people as number,
      {entryFee, hourlyFee, includedMinutes},
    );

    transaction.update(sessionRef, {
      endTime,
      fee,
      status: "completed",
      updatedAt: FieldValue.serverTimestamp(),
    });
    const seatId = session.seatId as string | undefined;
    if (seatId) {
      transaction.update(db.collection("seats").doc(seatId), {
        status: "available",
        updatedAt: FieldValue.serverTimestamp(),
      });
    }
    return {
      id: sessionSnapshot.id,
      ...session,
      endTime,
      fee,
      status: "completed",
    };
  });

  return {session: serialize(result)};
});

export const reportGameDamage = onCall(
  callableOptions,
  async (request) => {
    const input = asRecord(request.data);
    const gameId = asString(input.gameId, "桌游");
    const count = asPositiveInteger(input.count, "报损数量", 100);
    const gameRef = db.collection("games").doc(gameId);

    const result = await db.runTransaction(async (transaction) => {
      const gameSnapshot = await transaction.get(gameRef);
      const game = gameSnapshot.data();
      if (!game) {
        throw new HttpsError("not-found", "桌游不存在");
      }
      requireStoreStaff(request, game.storeId as string);
      const totalCount = game.totalCount as number;
      const availableCount = game.availableCount as number;
      if (count > totalCount) {
        throw new HttpsError("invalid-argument", "报损数量不正确");
      }
      const borrowedCount = totalCount - availableCount;
      const newTotal = totalCount - count;
      const newAvailable = Math.max(0, newTotal - borrowedCount);
      const status = newTotal === 0 ? "archived" : game.status;
      transaction.update(gameRef, {
        totalCount: newTotal,
        availableCount: newAvailable,
        status,
        updatedAt: FieldValue.serverTimestamp(),
      });
      return {
        id: gameSnapshot.id,
        ...game,
        totalCount: newTotal,
        availableCount: newAvailable,
        status,
      };
    });

    return {game: serialize(result)};
  },
);

export const setStoreCheckinCode = onCall(
  callableOptions,
  async (request) => {
    const input = asRecord(request.data);
    const storeId = asString(input.storeId, "门店");
    const checkinCode = asString(input.checkinCode, "签到码");
    requireStoreStaff(request, storeId);
    if (checkinCode.length < 4 || checkinCode.length > 32) {
      throw new HttpsError(
        "invalid-argument",
        "签到码长度必须为 4 到 32 位",
      );
    }
    await db.collection("store_secrets").doc(storeId).set({
      checkinCodeHash: hashCheckinCode(storeId, checkinCode),
      updatedAt: FieldValue.serverTimestamp(),
    });
    return {success: true};
  },
);
