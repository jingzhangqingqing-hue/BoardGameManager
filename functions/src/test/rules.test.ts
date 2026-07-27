import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test, {after, before, beforeEach} from "node:test";

import {
  RulesTestEnvironment,
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection,
  doc,
  getDoc,
  getDocs,
  query,
  setDoc,
  updateDoc,
  where,
} from "firebase/firestore";

let environment: RulesTestEnvironment;

before(async () => {
  environment = await initializeTestEnvironment({
    projectId: "demo-boardgame-shop",
    firestore: {
      host: "127.0.0.1",
      port: 8080,
      rules: readFileSync("../firestore.rules", "utf8"),
    },
  });
});

beforeEach(async () => {
  await environment.clearFirestore();
  await environment.withSecurityRulesDisabled(async (context) => {
    const firestore = context.firestore();
    await setDoc(doc(firestore, "stores", "store-1"), {
      name: "Test Store",
      address: "Test Address",
    });
    await setDoc(doc(firestore, "store_secrets", "store-1"), {
      checkinCodeHash: "not-readable",
    });
    await setDoc(doc(firestore, "users", "user-1"), {
      name: "Customer",
      memberLevel: "normal",
      role: "customer",
      linkedAccounts: null,
    });
    await setDoc(doc(firestore, "games", "game-1"), {
      storeId: "store-1",
      name: "Test Game",
      totalCount: 3,
      availableCount: 3,
      status: "available",
    });
    await setDoc(doc(firestore, "sessions", "session-1"), {
      userId: "user-1",
      storeId: "store-1",
      status: "active",
    });
    await setDoc(doc(firestore, "sessions", "session-2"), {
      userId: "user-2",
      storeId: "store-1",
      status: "active",
    });
    await setDoc(doc(firestore, "orders", "order-1"), {
      userId: "user-1",
      storeId: "store-1",
      status: "pending",
    });
  });
});

after(async () => {
  await environment.cleanup();
});

test("store data requires authentication", async () => {
  const anonymous = environment.unauthenticatedContext().firestore();
  const customer = environment
    .authenticatedContext("user-1", {role: "customer"})
    .firestore();

  await assertFails(getDoc(doc(anonymous, "stores", "store-1")));
  await assertSucceeds(getDoc(doc(customer, "stores", "store-1")));
  await assertFails(getDoc(doc(customer, "store_secrets", "store-1")));
});

test("critical transaction collections reject direct client creates", async () => {
  const customer = environment
    .authenticatedContext("user-1", {role: "customer"})
    .firestore();
  const attempts = [
    setDoc(doc(customer, "bookings", "booking-1"), {
      userId: "user-1",
      storeId: "store-1",
    }),
    setDoc(doc(customer, "sessions", "session-1"), {
      userId: "user-1",
      storeId: "store-1",
    }),
    setDoc(doc(customer, "orders", "order-1"), {
      userId: "user-1",
      storeId: "store-1",
    }),
    setDoc(doc(customer, "game_borrows", "borrow-1"), {
      userId: "user-1",
      storeId: "store-1",
    }),
  ];

  for (const attempt of attempts) {
    await assertFails(attempt);
  }
});

test("customer session queries must be scoped to the current user", async () => {
  const customer = environment
    .authenticatedContext("user-1", {role: "customer"})
    .firestore();
  const sessions = collection(customer, "sessions");

  await assertFails(
    getDocs(
      query(
        sessions,
        where("storeId", "==", "store-1"),
        where("status", "==", "active"),
      ),
    ),
  );
  await assertSucceeds(
    getDocs(
      query(
        sessions,
        where("storeId", "==", "store-1"),
        where("status", "==", "active"),
        where("userId", "==", "user-1"),
      ),
    ),
  );
});

test("customer can edit profile but cannot promote role or store tokens", async () => {
  const customer = environment
    .authenticatedContext("user-1", {role: "customer"})
    .firestore();
  const userRef = doc(customer, "users", "user-1");

  await assertSucceeds(updateDoc(userRef, {name: "New Name"}));
  await assertFails(updateDoc(userRef, {role: "admin"}));
  await assertFails(
    updateDoc(userRef, {
      linkedAccounts: {
        bgg: {username: "tester", oauthToken: "secret"},
      },
    }),
  );
});

test("admin inventory updates must preserve valid bounds", async () => {
  const admin = environment
    .authenticatedContext("admin-1", {role: "admin"})
    .firestore();
  const gameRef = doc(admin, "games", "game-1");

  await assertSucceeds(updateDoc(gameRef, {availableCount: 2}));
  await assertFails(updateDoc(gameRef, {availableCount: 4}));
});

test("order statuses only move forward", async () => {
  const admin = environment
    .authenticatedContext("admin-1", {role: "admin"})
    .firestore();
  const orderRef = doc(admin, "orders", "order-1");

  await assertSucceeds(updateDoc(orderRef, {status: "processing"}));
  await assertFails(updateDoc(orderRef, {status: "pending"}));
  await assertSucceeds(updateDoc(orderRef, {status: "completed"}));
});

test("game records are private to their owner", async () => {
  const owner = environment
    .authenticatedContext("user-1", {role: "customer"})
    .firestore();
  const other = environment
    .authenticatedContext("user-2", {role: "customer"})
    .firestore();
  const payload = {
    ownerId: "user-1",
    sessionId: "session-1",
    gameId: "game-1",
    date: new Date(),
    scores: [{userName: "Customer", score: 10}],
  };

  await assertSucceeds(
    setDoc(doc(owner, "game_records", "record-1"), payload),
  );
  await assertFails(
    setDoc(doc(other, "game_records", "record-2"), payload),
  );
  await assertFails(
    updateDoc(doc(owner, "game_records", "record-1"), {
      ownerId: "user-2",
    }),
  );
  const snapshot = await getDoc(
    doc(owner, "game_records", "record-1"),
  );
  assert.equal(snapshot.exists(), true);
});
