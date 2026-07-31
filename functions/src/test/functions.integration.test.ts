import assert from "node:assert/strict";
import test, {after} from "node:test";

import {
  FirebaseApp,
  deleteApp,
  initializeApp,
} from "firebase/app";
import {
  connectAuthEmulator,
  getAuth,
  signInAnonymously,
} from "firebase/auth";
import {
  connectFunctionsEmulator,
  getFunctions,
  httpsCallable,
} from "firebase/functions";

const projectId = "demo-boardgame-shop";
const apps: FirebaseApp[] = [];

async function createClient(name: string) {
  const app = initializeApp(
    {
      apiKey: "demo-api-key",
      appId: `1:1:web:${name}`,
      projectId,
    },
    name,
  );
  apps.push(app);
  const auth = getAuth(app);
  connectAuthEmulator(auth, "http://127.0.0.1:9099", {
    disableWarnings: true,
  });
  await signInAnonymously(auth);
  const functions = getFunctions(app, "asia-east1");
  connectFunctionsEmulator(functions, "127.0.0.1", 5001);
  return functions;
}

after(async () => {
  await Promise.all(apps.map(deleteApp));
});

test("check-in validates the code on the server", async () => {
  const functions = await createClient("checkin-client");
  const checkIn = httpsCallable(functions, "checkIn");

  await assert.rejects(
    checkIn({
      storeId: "store-1",
      seatId: "store-1-seat-0",
      people: 2,
      checkinCode: "0000",
    }),
    (error: unknown) =>
      (error as {code?: string}).code === "functions/permission-denied",
  );

  const result = await checkIn({
    storeId: "store-1",
    seatId: "store-1-seat-0",
    people: 2,
    checkinCode: "8888",
  });
  const session = (result.data as {session?: Record<string, unknown>}).session;
  assert.equal(session?.status, "active");
});

test("concurrent reservations cannot double-book a seat", async () => {
  const [firstFunctions, secondFunctions] = await Promise.all([
    createClient("booking-client-a"),
    createClient("booking-client-b"),
  ]);
  const firstReserve = httpsCallable(firstFunctions, "reserveSeat");
  const secondReserve = httpsCallable(secondFunctions, "reserveSeat");
  const startAt = new Date(Date.now() + 60 * 60 * 1000);
  startAt.setSeconds(0, 0);
  const endAt = new Date(startAt.getTime() + 2 * 60 * 60 * 1000);
  const request = {
    storeId: "store-1",
    seatId: "store-1-seat-1",
    startAt: startAt.toISOString(),
    endAt: endAt.toISOString(),
    time: `${startAt.getHours().toString().padStart(2, "0")}:${startAt
      .getMinutes()
      .toString()
      .padStart(2, "0")}`,
    people: 2,
    durationMinutes: 120,
  };

  const results = await Promise.allSettled([
    firstReserve(request),
    secondReserve(request),
  ]);
  assert.equal(
    results.filter((result) => result.status === "fulfilled").length,
    1,
  );
  assert.equal(
    results.filter((result) => result.status === "rejected").length,
    1,
  );
});
