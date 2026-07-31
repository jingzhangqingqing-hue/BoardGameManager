import {createHash} from "node:crypto";

import {FieldValue, Timestamp} from "firebase-admin/firestore";
import {defineSecret} from "firebase-functions/params";
import {HttpsError, onCall} from "firebase-functions/v2/https";

import {auth, db} from "./firebase";
import {
  asRecord,
  asString,
  region,
  requireAuth,
} from "./shared";

const wechatAppId = defineSecret("WECHAT_APP_ID");
const wechatAppSecret = defineSecret("WECHAT_APP_SECRET");

export const signInWithWechat = onCall(
  {
    region,
    secrets: [wechatAppId, wechatAppSecret],
  },
  async (request) => {
    const input = asRecord(request.data);
    const authorizationCode = asString(
      input.authorizationCode,
      "微信授权码",
    );
    const query = new URLSearchParams({
      appid: wechatAppId.value(),
      secret: wechatAppSecret.value(),
      code: authorizationCode,
      grant_type: "authorization_code",
    });
    const response = await fetch(
      `https://api.weixin.qq.com/sns/oauth2/access_token?${query}`,
    );
    const payload = (await response.json()) as Record<string, unknown>;
    if (
      !response.ok ||
      typeof payload.openid !== "string" ||
      payload.openid.length === 0
    ) {
      throw new HttpsError(
        "permission-denied",
        typeof payload.errmsg === "string"
          ? payload.errmsg
          : "微信授权失败",
      );
    }

    const openId = payload.openid;
    const stableId =
      typeof payload.unionid === "string" ? payload.unionid : openId;
    const uid = `wechat-${createHash("sha256")
      .update(stableId)
      .digest("hex")
      .slice(0, 40)}`;
    await db.collection("users").doc(uid).set(
      {
        wechatOpenid: openId,
        role: "customer",
        memberLevel: "normal",
        updatedAt: FieldValue.serverTimestamp(),
        createdAt: FieldValue.serverTimestamp(),
      },
      {merge: true},
    );
    const customToken = await auth.createCustomToken(uid, {
      provider: "wechat",
    });
    return {customToken};
  },
);

const bggParameters: Record<string, Set<string>> = {
  thing: new Set(["id", "stats"]),
  search: new Set(["query", "type"]),
  collection: new Set([
    "username",
    "subtype",
    "excludesubtype",
    "own",
  ]),
};

export const fetchBggXml = onCall({region}, async (request) => {
  requireAuth(request);
  const input = asRecord(request.data);
  const endpoint = asString(input.endpoint, "BGG 接口");
  const allowed = bggParameters[endpoint];
  if (!allowed) {
    throw new HttpsError("invalid-argument", "不支持的 BGG 接口");
  }
  const rawParameters = asRecord(input.parameters ?? {}, "BGG 参数");
  const parameters = new URLSearchParams();
  for (const [key, value] of Object.entries(rawParameters)) {
    if (!allowed.has(key) || typeof value !== "string") continue;
    parameters.set(key, value);
  }
  if ([...parameters.keys()].length === 0) {
    throw new HttpsError("invalid-argument", "BGG 请求参数不能为空");
  }

  const cacheKey = createHash("sha256")
    .update(`${endpoint}?${parameters.toString()}`)
    .digest("hex");
  const cacheRef = db.collection("bgg_cache").doc(cacheKey);
  const cached = await cacheRef.get();
  const cachedData = cached.data();
  const maxAgeMinutes = endpoint === "collection" ? 15 : 7 * 24 * 60;
  if (
    cachedData?.body &&
    cachedData.cachedAt instanceof Timestamp &&
    Date.now() - cachedData.cachedAt.toMillis() < maxAgeMinutes * 60_000
  ) {
    return {status: 200, body: cachedData.body, cached: true};
  }

  const response = await fetch(
    `https://boardgamegeek.com/xmlapi2/${endpoint}?${parameters}`,
    {
      headers: {
        Accept: "application/xml,text/xml",
        "User-Agent": "BoardGameManager/1.0",
      },
    },
  );
  const body = await response.text();
  if (response.status === 200) {
    await cacheRef.set({
      endpoint,
      parameters: Object.fromEntries(parameters),
      body,
      cachedAt: FieldValue.serverTimestamp(),
    });
  }
  return {status: response.status, body, cached: false};
});
