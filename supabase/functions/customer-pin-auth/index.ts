import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient, type User } from "@supabase/supabase-js";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

type Json = Record<string, unknown>;

function json(body: Json, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function environmentKey(legacyName: string, dictionaryName: string): string {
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

function normalizeIndianPhone(value: unknown): string | null {
  if (typeof value !== "string") return null;
  let digits = value.replace(/\D/g, "");
  if (digits.length === 12 && digits.startsWith("91")) digits = digits.slice(2);
  if (digits.length === 11 && digits.startsWith("0")) digits = digits.slice(1);
  return /^[6-9][0-9]{9}$/.test(digits) ? `+91${digits}` : null;
}

function validPin(value: unknown): value is string {
  return typeof value === "string" && /^[0-9]{4}$/.test(value);
}

function randomPassword(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(32));
  return `Aa1!${Array.from(bytes)
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("")}`;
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

async function pinProof(
  serverSecret: string,
  phone: string,
  pin: string,
): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(serverSecret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(`${phone}:${pin}`),
  );
  return Array.from(new Uint8Array(signature))
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

function sessionPayload(session: {
  access_token: string;
  refresh_token: string;
  expires_at?: number;
}): Json {
  return {
    session: {
      access_token: session.access_token,
      refresh_token: session.refresh_token,
      expires_at: session.expires_at,
    },
  };
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return json({ error: "Method not allowed.", code: "method_not_allowed" }, 405);
  }

  const requestId = crypto.randomUUID();
  const supabaseUrl = Deno.env.get("SUPABASE_URL")?.trim() ?? "";
  const anonKey = environmentKey("SUPABASE_ANON_KEY", "SUPABASE_PUBLISHABLE_KEYS");
  const serviceKey = environmentKey(
    "SUPABASE_SERVICE_ROLE_KEY",
    "SUPABASE_SECRET_KEYS",
  );
  if (!supabaseUrl || !anonKey || !serviceKey) {
    return json(
      { error: "Authentication is temporarily unavailable.", code: "not_configured" },
      503,
    );
  }

  let body: Json;
  try {
    body = await request.json();
  } catch (_) {
    return json({ error: "Invalid request.", code: "invalid_request" }, 400);
  }

  const action = typeof body.action === "string" ? body.action : "";
  const service = createClient(supabaseUrl, serviceKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const publicClient = createClient(supabaseUrl, anonKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  let stage = action || "request";

  async function deleteCreatedUser(userId: string): Promise<void> {
    try {
      const { error } = await service.auth.admin.deleteUser(userId);
      if (error) {
        console.error(JSON.stringify({
          event: "customer_auth_cleanup_failed",
          request_id: requestId,
          error_class: error.name ?? "unknown",
        }));
      }
    } catch (error) {
      console.error(JSON.stringify({
        event: "customer_auth_cleanup_failed",
        request_id: requestId,
        error_class: error instanceof Error ? error.name : "unknown",
      }));
    }
  }

  async function issuePhoneSession(userId: string, phone: string) {
    const { data: userData, error: userError } = await service.auth.admin
      .getUserById(userId);
    if (userError || !userData.user) throw userError ?? new Error("User missing");
    if (userData.user.app_metadata?.internal_admin_gate === true) {
      throw new Error("Invalid customer identity");
    }

    const password = randomPassword();
    const email = userData.user.email;
    if (!email) throw new Error("Customer Auth identifier missing");
    const { error: updateError } = await service.auth.admin.updateUserById(
      userId,
      {
        password,
        app_metadata: {
          ...userData.user.app_metadata,
          customer_pin_auth: true,
        },
        user_metadata: {
          ...userData.user.user_metadata,
          customer_phone: phone,
        },
      },
    );
    if (updateError) throw updateError;

    const { data, error } = await publicClient.auth.signInWithPassword({
      email,
      password,
    });
    if (error || !data.session) throw error ?? new Error("Session missing");
    return data.session;
  }

  async function authenticatedUser(): Promise<User | null> {
    const authorization = request.headers.get("authorization") ?? "";
    const token = authorization.startsWith("Bearer ")
      ? authorization.slice(7).trim()
      : "";
    if (!token) return null;
    const { data, error } = await publicClient.auth.getUser(token);
    if (error || data.user?.app_metadata?.internal_admin_gate === true) return null;
    return data.user;
  }

  try {
    if (action === "register") {
      const phone = normalizeIndianPhone(body.phone);
      const pin = body.pin;
      if (!phone || !validPin(pin)) {
        return json({ error: "Invalid mobile number or PIN.", code: "invalid_input" }, 400);
      }

      stage = "register_lookup";
      const { data: existing, error: lookupError } = await service
        .from("customers")
        .select("id")
        .eq("phone", phone)
        .maybeSingle();
      if (lookupError) throw lookupError;
      if (existing) {
        const { data: enrolled, error: enrollmentError } = await service.rpc(
          "customer_pin_is_enrolled",
          { p_user_id: existing.id },
        );
        if (enrollmentError) throw enrollmentError;
        if (enrolled !== true) {
          return json(
            {
              error: "This mobile number belongs to an older account. Link that account to a PIN first.",
              code: "legacy_account",
            },
            409,
          );
        }
        return json(
          { error: "An account already exists for this mobile number.", code: "duplicate_phone" },
          409,
        );
      }

      const initialPassword = randomPassword();
      const internalEmail = `${await sha256(phone)}@customer.apni-dukaan.internal`;
      stage = "register_create_user";
      const { data: created, error: createError } = await service.auth.admin
        .createUser({
          email: internalEmail,
          password: initialPassword,
          email_confirm: true,
          app_metadata: { customer_pin_auth: true },
          user_metadata: { customer_phone: phone },
        });
      if (createError || !created.user) {
        if (createError?.message.toLowerCase().includes("already")) {
          return json(
            { error: "An account already exists for this mobile number.", code: "duplicate_phone" },
            409,
          );
        }
        throw createError ?? new Error("User creation failed");
      }

      stage = "register_profile";
      const { error: profileError } = await service
        .from("customers")
        .update({ phone, email: null })
        .eq("id", created.user.id);
      if (profileError) {
        await deleteCreatedUser(created.user.id);
        throw profileError;
      }

      const phoneHash = await sha256(phone);
      const proof = await pinProof(serviceKey, phone, pin);
      stage = "register_store_pin";
      const { data: registered, error: registerError } = await service.rpc(
        "register_customer_pin",
        { p_user_id: created.user.id, p_phone_hash: phoneHash, p_pin_proof: proof },
      );
      if (registerError || registered !== true) {
        await deleteCreatedUser(created.user.id);
        throw registerError ?? new Error("PIN registration failed");
      }

      stage = "register_create_session";
      const session = await issuePhoneSession(created.user.id, phone);
      return json(sessionPayload(session), 201);
    }

    if (action === "login") {
      const phone = normalizeIndianPhone(body.phone);
      const pin = body.pin;
      if (!phone || !validPin(pin)) {
        return json({ error: "Mobile number or PIN is incorrect.", code: "invalid_credentials" }, 401);
      }

      const phoneHash = await sha256(phone);
      const proof = await pinProof(serviceKey, phone, pin);
      stage = "login_verify_pin";
      const { data, error } = await service.rpc("verify_customer_pin", {
        p_phone_hash: phoneHash,
        p_pin_proof: proof,
      });
      if (error) throw error;
      const result = Array.isArray(data) ? data[0] : null;
      if (result?.result === "locked" || result?.result === "throttled") {
        return json(
          { error: "Too many attempts. Try again later.", code: "temporarily_locked" },
          429,
        );
      }
      if (result?.result !== "ok" || typeof result?.matched_user_id !== "string") {
        return json({ error: "Mobile number or PIN is incorrect.", code: "invalid_credentials" }, 401);
      }

      stage = "login_create_session";
      const session = await issuePhoneSession(result.matched_user_id, phone);
      return json(sessionPayload(session));
    }

    if (action === "migrate") {
      const phone = normalizeIndianPhone(body.phone);
      const pin = body.pin;
      const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
      const password = typeof body.password === "string" ? body.password : "";
      if (!phone || !validPin(pin) || !email || !password) {
        return json({ error: "Could not verify the old account.", code: "migration_failed" }, 401);
      }

      const { data: legacy, error: legacyError } = await publicClient.auth
        .signInWithPassword({ email, password });
      if (legacyError || !legacy.user) {
        return json({ error: "Could not verify the old account.", code: "migration_failed" }, 401);
      }
      const { data: customer, error: customerError } = await service
        .from("customers")
        .select("id,phone")
        .eq("id", legacy.user.id)
        .eq("phone", phone)
        .maybeSingle();
      if (customerError || !customer) {
        return json({ error: "Could not verify the old account.", code: "migration_failed" }, 401);
      }

      const phoneHash = await sha256(phone);
      const { data: enrolled } = await service.rpc("customer_pin_is_enrolled", {
        p_user_id: legacy.user.id,
      });
      if (enrolled === true) {
        return json(
          { error: "A PIN is already set for this account. Please sign in.", code: "already_enrolled" },
          409,
        );
      }

      const proof = await pinProof(serviceKey, phone, pin);
      const { data: registered, error: registerError } = await service.rpc(
        "register_customer_pin",
        { p_user_id: legacy.user.id, p_phone_hash: phoneHash, p_pin_proof: proof },
      );
      if (registerError || registered !== true) {
        throw registerError ?? new Error("PIN enrollment failed");
      }

      const session = await issuePhoneSession(legacy.user.id, phone);
      return json(sessionPayload(session));
    }

    if (action === "status" || action === "enroll" || action === "change") {
      const user = await authenticatedUser();
      if (!user) {
        return json({ error: "Session expired.", code: "session_expired" }, 401);
      }
      const { data: customer, error: customerError } = await service
        .from("customers")
        .select("phone")
        .eq("id", user.id)
        .single();
      const phone = normalizeIndianPhone(customer?.phone);
      if (customerError || !phone) {
        return json({ error: "Customer profile is unavailable.", code: "profile_unavailable" }, 409);
      }
      const { data: enrolled, error: statusError } = await service.rpc(
        "customer_pin_is_enrolled",
        { p_user_id: user.id },
      );
      if (statusError) throw statusError;
      if (action === "status") return json({ enrolled: enrolled === true });

      if (action === "enroll") {
        const pin = body.pin;
        if (!validPin(pin)) {
          return json({ error: "PIN must contain exactly 4 digits.", code: "invalid_pin" }, 400);
        }
        if (enrolled === true) {
          return json({ error: "A PIN is already set.", code: "already_enrolled" }, 409);
        }
        const phoneHash = await sha256(phone);
        const proof = await pinProof(serviceKey, phone, pin);
        const { data: registered, error: registerError } = await service.rpc(
          "register_customer_pin",
          { p_user_id: user.id, p_phone_hash: phoneHash, p_pin_proof: proof },
        );
        if (registerError || registered !== true) throw registerError ?? new Error("Enrollment failed");
        return json({ updated: true });
      }

      const currentPin = body.current_pin;
      const newPin = body.new_pin;
      if (!validPin(currentPin) || !validPin(newPin) || currentPin === newPin) {
        return json({ error: "Invalid PIN change request.", code: "invalid_pin" }, 400);
      }
      if (enrolled !== true) {
        return json({ error: "Create a PIN first.", code: "not_enrolled" }, 409);
      }
      const phoneHash = await sha256(phone);
      const currentProof = await pinProof(serviceKey, phone, currentPin);
      const { data: verified, error: verifyError } = await service.rpc(
        "verify_customer_pin",
        { p_phone_hash: phoneHash, p_pin_proof: currentProof },
      );
      if (verifyError) throw verifyError;
      const verification = Array.isArray(verified) ? verified[0] : null;
      if (verification?.result === "locked" || verification?.result === "throttled") {
        return json({ error: "Too many attempts. Try again later.", code: "temporarily_locked" }, 429);
      }
      if (verification?.result !== "ok" || verification?.matched_user_id !== user.id) {
        return json({ error: "Current PIN is incorrect.", code: "invalid_current_pin" }, 401);
      }
      const nextProof = await pinProof(serviceKey, phone, newPin);
      const { data: updated, error: updateError } = await service.rpc(
        "replace_customer_pin",
        { p_user_id: user.id, p_new_pin_proof: nextProof },
      );
      if (updateError || updated !== true) throw updateError ?? new Error("PIN update failed");
      return json({ updated: true });
    }

    return json({ error: "Invalid request.", code: "invalid_action" }, 400);
  } catch (error) {
    console.error(JSON.stringify({
      event: "customer_pin_auth_failed",
      request_id: requestId,
      stage,
      error_class: error instanceof Error ? error.name : "unknown",
    }));
    return json(
      {
        error: "Authentication is temporarily unavailable.",
        code: "service_unavailable",
        request_id: requestId,
      },
      503,
    );
  }
});
