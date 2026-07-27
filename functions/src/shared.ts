import {DocumentData, Timestamp} from "firebase-admin/firestore";
import {HttpsError} from "firebase-functions/v2/https";

export const region =
  process.env.FIREBASE_FUNCTIONS_REGION ?? "asia-east1";

interface AuthContext {
  uid: string;
  token: Record<string, unknown>;
}

interface AuthenticatedRequest {
  auth?: AuthContext;
}

export function requireAuth(request: AuthenticatedRequest): AuthContext {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "请先登录");
  }
  return request.auth;
}

export function requireStoreStaff(
  request: AuthenticatedRequest,
  storeId: string,
): AuthContext {
  const auth = requireAuth(request);
  if (!isStoreStaff(auth.token, storeId)) {
    throw new HttpsError(
      "permission-denied",
      "当前账号没有该门店的管理权限",
    );
  }
  return auth;
}

export function isStoreStaff(
  token: Record<string, unknown>,
  storeId: string,
): boolean {
  if (token.role === "admin") return true;
  const storeIds = Array.isArray(token.storeIds) ? token.storeIds : [];
  return token.role === "staff" && storeIds.includes(storeId);
}

export function asRecord(
  value: unknown,
  label = "请求参数",
): Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) {
    throw new HttpsError("invalid-argument", `${label}格式不正确`);
  }
  return value as Record<string, unknown>;
}

export function asString(
  value: unknown,
  label: string,
  options: {allowEmpty?: boolean} = {},
): string {
  if (typeof value !== "string") {
    throw new HttpsError("invalid-argument", `${label}格式不正确`);
  }
  const result = value.trim();
  if (!options.allowEmpty && result.length === 0) {
    throw new HttpsError("invalid-argument", `请填写${label}`);
  }
  return result;
}

export function asPositiveInteger(
  value: unknown,
  label: string,
  maximum = Number.MAX_SAFE_INTEGER,
): number {
  if (
    typeof value !== "number" ||
    !Number.isInteger(value) ||
    value <= 0 ||
    value > maximum
  ) {
    throw new HttpsError("invalid-argument", `${label}不正确`);
  }
  return value;
}

export function asDate(value: unknown, label: string): Date {
  if (typeof value !== "string") {
    throw new HttpsError("invalid-argument", `${label}格式不正确`);
  }
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    throw new HttpsError("invalid-argument", `${label}格式不正确`);
  }
  return date;
}

export function serialize(value: unknown): unknown {
  if (value instanceof Timestamp) {
    return value.toDate().toISOString();
  }
  if (value instanceof Date) {
    return value.toISOString();
  }
  if (Array.isArray(value)) {
    return value.map(serialize);
  }
  if (value !== null && typeof value === "object") {
    return Object.fromEntries(
      Object.entries(value).map(([key, item]) => [key, serialize(item)]),
    );
  }
  return value;
}

export function withId(
  id: string,
  data: DocumentData,
): Record<string, unknown> {
  return serialize({id, ...data}) as Record<string, unknown>;
}
