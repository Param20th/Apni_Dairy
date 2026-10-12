import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "@supabase/supabase-js";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const adminEmail = "dashboard-admin@apni-dukaan.internal";
const sessionHours = 6;
const maximumAttempts = 5;
const blockMinutes = 15;

function json(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function constantTimeEquals(left: string, right: string): boolean {
  const leftBytes = new TextEncoder().encode(left);
  const rightBytes = new TextEncoder().encode(right);
  const length = Math.max(leftBytes.length, rightBytes.length);
  let difference = leftBytes.length ^ rightBytes.length;

  for (let index = 0; index < length; index += 1) {
    difference |= (leftBytes[index] ?? 0) ^ (rightBytes[index] ?? 0);
  }
  return difference === 0;
}

async function sha256(value: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(value),
  );
  return Array.from(new Uint8Array(digest))
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

function randomPassword(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(32));
  return Array.from(bytes)
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

function environmentKey(
  legacyName: string,
  dictionaryName: string,
): string {
  const legacy = Deno.env.get(legacyName)?.trim();
  if (legacy) return legacy;
  try {
    const dictionary = JSON.parse(Deno.env.get(dictionaryName) ?? "{}");
    const defaultKey = dictionary?.default;
    return typeof defaultKey === "string" ? defaultKey.trim() : "";
  } catch (_) {
    return "";
  }
}

function authAdminHeaders(key: string): HeadersInit {
  const headers: Record<string, string> = {
    apikey: key,
    "Content-Type": "application/json",
  };
  // New sb_secret keys must be sent only as `apikey`; legacy service_role
  // JWTs require the bearer header for Auth Admin endpoints.
  if (!key.startsWith("sb_")) headers.Authorization = `Bearer ${key}`;
  return headers;
}

async function authAdminRequest(
  baseUrl: string,
  key: string,
  path: string,
  init: RequestInit = {},
): Promise<Record<string, any>> {
  const response = await fetch(`${baseUrl}/auth/v1/admin${path}`, {
    ...init,
    headers: { ...authAdminHeaders(key), ...init.headers },
  });
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new Error(`Auth admin request failed (${response.status}).`);
  }
  return payload;
}

function dataApiHeaders(key: string, prefer?: string): HeadersInit {
  const headers: Record<string, string> = {
    apikey: key,
    "Content-Type": "application/json",
  };
  if (prefer) headers.Prefer = prefer;
  if (!key.startsWith("sb_")) headers.Authorization = `Bearer ${key}`;
  return headers;
}

async function dataApiRequest(
  baseUrl: string,
  key: string,
  table: string,
  init: RequestInit = {},
): Promise<any> {
  const response = await fetch(`${baseUrl}/rest/v1/${table}`, {
    ...init,
    headers: { ...dataApiHeaders(key), ...init.headers },
  });
  const payload = await response.json().catch(() => null);
  if (!response.ok) {
    throw new Error(`Database request failed (${response.status}).`);
  }
  return payload;
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return json({ error: "Method not allowed." }, 405);
  }

  const requestId = crypto.randomUUID();
  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = environmentKey(
    "SUPABASE_ANON_KEY",
    "SUPABASE_PUBLISHABLE_KEYS",
  );
  const serviceRoleKey = environmentKey(
    "SUPABASE_SERVICE_ROLE_KEY",
    "SUPABASE_SECRET_KEYS",
  );
  const expectedPassword = Deno.env.get("ADMIN_GATE_PASSWORD") ?? "";

  if (!supabaseUrl || !anonKey || !serviceRoleKey || !expectedPassword) {
    return json({ error: "Admin access is not configured." }, 503);
  }

  let suppliedPassword = "";
  let stage = "clear_rate_limit";
  try {
    const body = await request.json();
    suppliedPassword = typeof body?.password === "string" ? body.password : "";
  } catch (_) {
    return json({ error: "Invalid request." }, 400);
  }
  if (!suppliedPassword || suppliedPassword.length > 256) {
    return json({ error: "Invalid password." }, 401);
  }

  const clientAddress =
    request.headers.get("cf-connecting-ip") ??
    request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ??
    "unknown";
  const userAgent = request.headers.get("user-agent") ?? "unknown";
  const fingerprint = await sha256(`${clientAddress}|${userAgent}`);

  let attempts: any;
  try {
    attempts = await dataApiRequest(
      supabaseUrl,
      serviceRoleKey,
      "admin_login_attempts?select=failed_attempts,blocked_until&fingerprint_hash=eq." +
        fingerprint,
    );
  } catch (error) {
    console.error(JSON.stringify({
      event: "admin_gate_rate_limit_check_failed",
      request_id: requestId,
      error_class: error instanceof Error ? error.name : "unknown",
    }));
    return json(
      {
        error: "Admin access is temporarily unavailable.",
        code: "admin_service_unavailable",
        request_id: requestId,
      },
      503,
    );
  }
  const attempt = Array.isArray(attempts) ? attempts[0] : null;

  const blockedUntil = attempt?.blocked_until
    ? new Date(attempt.blocked_until)
    : null;
  if (blockedUntil && blockedUntil.getTime() > Date.now()) {
    return json(
      { error: "Too many attempts. Try again later." },
      429,
    );
  }

  if (!constantTimeEquals(suppliedPassword, expectedPassword)) {
    const failedAttempts = (attempt?.failed_attempts ?? 0) + 1;
    const nextBlockedUntil = failedAttempts >= maximumAttempts
      ? new Date(Date.now() + blockMinutes * 60 * 1000).toISOString()
      : null;
    try {
      await dataApiRequest(
        supabaseUrl,
        serviceRoleKey,
        "admin_login_attempts",
        {
          method: "POST",
          headers: { Prefer: "resolution=merge-duplicates,return=minimal" },
          body: JSON.stringify({
            fingerprint_hash: fingerprint,
            failed_attempts: nextBlockedUntil ? 0 : failedAttempts,
            blocked_until: nextBlockedUntil,
            updated_at: new Date().toISOString(),
          }),
        },
      );
    } catch (_) {
      console.error("Unable to update admin gate rate limit state.");
    }
    return json({ error: "Invalid password." }, 401);
  }

  try {
    await dataApiRequest(
      supabaseUrl,
      serviceRoleKey,
      "admin_login_attempts?fingerprint_hash=eq." + fingerprint,
      { method: "DELETE" },
    );

    stage = "list_users";
    let adminUserId: string | null = null;
    for (let page = 1; page <= 10 && !adminUserId; page += 1) {
      const data = await authAdminRequest(
        supabaseUrl,
        serviceRoleKey,
        `/users?page=${page}&per_page=1000`,
      );
      const users = Array.isArray(data.users) ? data.users : [];
      adminUserId = users.find((user) => user.email === adminEmail)?.id ?? null;
      if (users.length < 1000) break;
    }

    const temporaryPassword = randomPassword();
    if (!adminUserId) {
      stage = "create_user";
      const data = await authAdminRequest(supabaseUrl, serviceRoleKey, "/users", {
        method: "POST",
        body: JSON.stringify({
          email: adminEmail,
          password: temporaryPassword,
          email_confirm: true,
          app_metadata: { internal_admin_gate: true },
        }),
      });
      if (!data.id) throw new Error("Admin user missing.");
      adminUserId = data.id;
    } else {
      stage = "update_user";
      await authAdminRequest(
        supabaseUrl,
        serviceRoleKey,
        `/users/${adminUserId}`,
        {
          method: "PUT",
          body: JSON.stringify({
            password: temporaryPassword,
            app_metadata: { internal_admin_gate: true },
          }),
        },
      );
    }

    stage = "grant_role";
    const validUntil = new Date(
      Date.now() + sessionHours * 60 * 60 * 1000,
    ).toISOString();
    await dataApiRequest(
      supabaseUrl,
      serviceRoleKey,
      "admin_users",
      {
        method: "POST",
        headers: { Prefer: "resolution=merge-duplicates,return=minimal" },
        body: JSON.stringify({
          user_id: adminUserId,
          role: "super_admin",
          active: true,
          session_valid_until: validUntil,
          updated_at: new Date().toISOString(),
        }),
      },
    );

    stage = "sign_in";
    const publicClient = createClient(supabaseUrl, anonKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const { data, error: signInError } = await publicClient.auth
      .signInWithPassword({ email: adminEmail, password: temporaryPassword });
    if (signInError || !data.session) {
      throw signInError ?? new Error("Admin session missing.");
    }

    return json({
      session: {
        access_token: data.session.access_token,
        refresh_token: data.session.refresh_token,
        expires_at: data.session.expires_at,
      },
      valid_until: validUntil,
    });
  } catch (error) {
    console.error(JSON.stringify({
      event: "admin_gate_session_failed",
      request_id: requestId,
      stage,
      error_class: error instanceof Error ? error.name : "unknown",
    }));
    return json(
      {
        error: "Admin access is temporarily unavailable.",
        code: "admin_service_unavailable",
        request_id: requestId,
      },
      503,
    );
  }
});
