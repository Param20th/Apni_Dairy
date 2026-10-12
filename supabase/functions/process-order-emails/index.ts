import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "@supabase/supabase-js";

const jsonHeaders = { "Content-Type": "application/json" };

function failureCode(error: unknown): string {
  const candidate = error instanceof Error ? error.message : "";
  const allowed = new Set([
    "customer_email_missing",
    "provider_rate_limited",
    "provider_failed",
    "database_failed",
  ]);
  return allowed.has(candidate) ? candidate : "unexpected_failure";
}

Deno.serve(async (request: Request) => {
  const requestId = crypto.randomUUID();
  if (request.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405, headers: jsonHeaders });
  }

  const workerSecret = Deno.env.get("ORDER_EMAIL_WORKER_SECRET");
  const resendKey = Deno.env.get("RESEND_API_KEY");
  const emailFrom = Deno.env.get("ORDER_EMAIL_FROM");
  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!workerSecret || !resendKey || !emailFrom || !url || !serviceKey) {
    return new Response(JSON.stringify({ error: "Email worker is not configured" }), { status: 503, headers: jsonHeaders });
  }
  if (request.headers.get("x-worker-secret") !== workerSecret) {
    return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401, headers: jsonHeaders });
  }

  const supabase = createClient(url, serviceKey, { auth: { persistSession: false } });
  const { data: events, error: claimError } = await supabase.rpc("claim_order_email_events", { p_limit: 10 });
  if (claimError) {
    console.error(JSON.stringify({
      event: "order_email_claim_failed",
      request_id: requestId,
      error_code: claimError.code ?? "unknown",
    }));
    return new Response(
      JSON.stringify({
        error: "Email processing is temporarily unavailable.",
        request_id: requestId,
      }),
      { status: 500, headers: jsonHeaders },
    );
  }

  let sent = 0;
  let failed = 0;
  for (const event of events ?? []) {
    try {
      const { data: order, error: orderError } = await supabase
        .from("orders")
        .select("*,customers(name,email),addresses(house_number,street,locality,postal_code),order_items(quantity,unit_price,line_total,unit,products(name_hi,name_en))")
        .eq("id", event.order_id)
        .single();
      if (orderError) throw new Error("database_failed");
      const recipient = order.customers?.email?.trim();
      if (!recipient) throw new Error("customer_email_missing");

      const { data: dairy } = await supabase
        .from("dairies")
        .select("name,phone,whatsapp_number")
        .eq("active", true)
        .order("created_at")
        .limit(1)
        .maybeSingle();
      const supportPhone = dairy?.phone ?? dairy?.whatsapp_number ?? "Not configured";
      const orderNumber = String(order.id).slice(0, 8).toUpperCase();
      const subject = emailSubject(event.event_type, orderNumber);
      const html = emailHtml(event.event_type, order, orderNumber, supportPhone, dairy?.name ?? "Apani Dairy");

      const response = await fetch("https://api.resend.com/emails", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${resendKey}`,
          "Content-Type": "application/json",
          "Idempotency-Key": event.event_key,
        },
        body: JSON.stringify({ from: emailFrom, to: [recipient], subject, html }),
      });
      if (!response.ok) {
        throw new Error(response.status === 429 ? "provider_rate_limited" : "provider_failed");
      }
      const { error: completeError } = await supabase.rpc("complete_order_email_event", {
        p_event_id: event.id,
        p_sent: true,
        p_error: null,
      });
      if (completeError) throw new Error("database_failed");
      sent++;
    } catch (error) {
      const code = failureCode(error);
      console.error(JSON.stringify({
        event: "order_email_event_failed",
        request_id: requestId,
        failure_code: code,
      }));
      await supabase.rpc("complete_order_email_event", {
        p_event_id: event.id,
        p_sent: false,
        p_error: code,
      });
      failed++;
    }
  }
  return new Response(JSON.stringify({ processed: (events ?? []).length, sent, failed }), { status: 200, headers: jsonHeaders });
});

function emailSubject(type: string, number: string): string {
  switch (type) {
    case "order_confirmed": return `Your Apani Dairy order #${number} is confirmed`;
    case "order_out_for_delivery": return `Your Apani Dairy order #${number} is out for delivery`;
    case "order_delivered": return `Your Apani Dairy order #${number} has been delivered`;
    default: return `Thank you for your order — Apani Dairy #${number}`;
  }
}

function emailHtml(type: string, order: Record<string, any>, number: string, supportPhone: string, businessName: string): string {
  const address = order.addresses ?? {};
  const rows = (order.order_items ?? []).map((item: Record<string, any>) => {
    const name = item.products?.name_en || item.products?.name_hi || "Product";
    return `<tr><td>${escapeHtml(name)}</td><td>${escapeHtml(String(item.quantity))} ${escapeHtml(item.unit ?? "")}</td><td>₹${escapeHtml(String(item.unit_price))}</td><td>₹${escapeHtml(String(item.line_total ?? Number(item.quantity) * Number(item.unit_price)))}</td></tr>`;
  }).join("");
  const milestone = type === "order_delivered"
    ? "Your order has been delivered. Please inspect it now."
    : type === "order_out_for_delivery"
      ? "Your order is out for delivery."
      : type === "order_confirmed"
        ? "Your order has been confirmed."
        : "Your order has been received.";
  return `<!doctype html><html><body style="font-family:Arial,sans-serif;color:#1F2933;line-height:1.5"><div style="max-width:640px;margin:auto;padding:24px"><h1 style="color:#1F7A4D">Thank you for ordering from ${escapeHtml(businessName)}</h1><p>${milestone}</p><h2>Order #${number}</h2><p><b>Order date:</b> ${escapeHtml(new Date(order.created_at).toLocaleString("en-IN", { timeZone: "Asia/Kolkata" }))}<br><b>Status:</b> ${escapeHtml(String(order.status).replaceAll("_", " "))}<br><b>Delivery:</b> ${escapeHtml(String(order.scheduled_date))}, ${escapeHtml(String(order.delivery_window))}<br><b>Payment:</b> ${escapeHtml(String(order.payment_method))}${order.payment_method === "upi" ? " — manual verification pending" : ""}<br><b>Address:</b> ${escapeHtml(`${address.house_number ?? ""} ${address.street ?? ""}, ${address.locality ?? ""} ${address.postal_code ?? ""}`)}</p><table style="border-collapse:collapse;width:100%"><thead><tr><th align="left">Product</th><th align="left">Quantity</th><th align="left">Price</th><th align="left">Total</th></tr></thead><tbody>${rows}</tbody></table><h2>Total: ₹${escapeHtml(String(order.total))}</h2><p>Open <b>My Orders → Order Details</b> for the latest order progress. This service does not use GPS tracking.</p><hr><h3>Need to inspect, correct, or report an issue with your order?</h3><p>Check the products, quantities, packaging, freshness, damage, leakage and missing items. Contact <b>Apani Dairy Support</b> by phone or WhatsApp: <b>${escapeHtml(supportPhone)}</b>.</p><p>Thank you for trusting Apani Dairy.</p></div></body></html>`;
}

function escapeHtml(value: string): string {
  return value.replace(/[&<>'"]/g, (character) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", "'": "&#39;", '"': "&quot;" }[character]!));
}
