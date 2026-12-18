import { initializeApp } from "firebase-admin/app";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { onCall, HttpsError } from "firebase-functions/v2/https";
import {
  onDocumentCreated,
  onDocumentUpdated,
} from "firebase-functions/v2/firestore";
import { createHmac, timingSafeEqual } from "node:crypto";
initializeApp();
const db = getFirestore();
function check(ok: unknown, message = "Invalid order") {
  if (!ok) throw new HttpsError("failed-precondition", message);
}
function id(v: any) {
  check(
    typeof v === "string" && /^[^/]{1,128}$/.test(v) && v !== "." && v !== "..",
  );
  return String(v);
}
function money(n: any) {
  check(Number.isSafeInteger(n) && n >= 0 && n <= 10000000);
  return Number(n);
}
export const createOrder = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in");
  const uid = auth.uid,
    tableId = id(data.tableId),
    ref = db.collection("orders").doc(id(data.id));
  check(
    Array.isArray(data.items) &&
      data.items.length > 0 &&
      data.items.length <= 60,
  );
  const day = new Date(Date.now() + 19800000)
    .toISOString()
    .slice(0, 10)
    .replaceAll("-", "");
  const counter = db.doc("counters/" + day);
  return db.runTransaction(async (t) => {
    const prev = (await t.get(ref)).data();
    if (prev) {
      check(prev.ownerUid === uid);
      return ref.id;
    }
    check(
      (await t.get(db.doc("tables/" + tableId))).get("active") === true,
      "Table unavailable",
    );
    const cfg = (await t.get(db.doc("config/pricing"))).data() ?? {};
    check(
      cfg.open !== false && cfg.acceptingOrders !== false,
      "Ordering is closed",
    );
    let subtotal = 0,
      discount = 0;
    const items = [];
    for (const row of data.items) {
      const productId = id(row.productId),
        qty = money(row.qty);
      const p = (await t.get(db.doc("products/" + productId))).data();
      check(
        p?.inStock === true && qty > 0 && qty <= 99,
        "Check quantities and availability",
      );
      check(
        Array.isArray(row.addOns) &&
          new Set(row.addOns).size === row.addOns.length &&
          typeof row.note === "string" &&
          row.note.length <= 200,
      );
      let unitPrice = money(p.price);
      for (const name of row.addOns) {
        const a = p.addOns?.find((a) => a.name === name);
        unitPrice += money(a?.price);
      }
      subtotal += qty * unitPrice;
      items.push({
        productId,
        qty,
        name: p.name,
        categoryId: p.categoryId,
        unitPrice,
        addOns: row.addOns,
        note: row.note,
        prepared: false,
      });
    }
    const couponCode = data.couponCode ?? null;
    if (couponCode) {
      const c = (
        await t.get(
          db.collection("coupons").where("code", "==", id(couponCode)).limit(1),
        )
      ).docs[0]?.data();
      check(
        c?.active === true &&
          c.expiresAt.toMillis() > Date.now() &&
          subtotal >= money(c.minCart),
        "Coupon unavailable",
      );
      discount = Math.min(
        subtotal,
        c.type === "percent"
          ? Math.round((subtotal * money(c.value)) / 100)
          : money(c.value),
      );
    }
    const gstPercent = cfg.gstPercent ?? 5,
      platformFee = money(cfg.platformFee ?? 10);
    check(
      typeof gstPercent === "number" && gstPercent >= 0 && gstPercent <= 100,
    );
    const gst = Math.round((subtotal * gstPercent) / 100),
      total = money(subtotal + gst + platformFee - discount);
    check(total === data.expectedTotal, "Price changed. Review the cart.");
    const n = ((await t.get(counter)).get("value") ?? 0) + 1;
    t.set(counter, { value: n });
    const timestamp = FieldValue.serverTimestamp();
    t.create(ref, {
      id: ref.id,
      ownerUid: uid,
      uid,
      tableId,
      items,
      preparedItems: items.map(() => false),
      timestamp,
      createdAt: timestamp,
      tokenNumber: "A-" + String(n).padStart(3, "0"),
      subtotal,
      gstPercent,
      gst,
      platformFee,
      discount,
      couponCode,
      total,
      status: "Pending",
      paymentMethod: "Pay at counter",
      paymentStatus: "Unpaid",
    });
    return ref.id;
  });
});
export const ready = onDocumentUpdated("orders/{id}", async (e) => {
  const d = e.data?.after.data();
  if (d?.status !== "Ready" || e.data.before.get("status") === "Ready") return;
  const token = (await db.doc("users/" + d.ownerUid).get()).get("fcmToken");
  if (token)
    await getMessaging().send({
      token,
      notification: { title: "ScanDine", body: "Your order is ready" },
      data: { orderId: e.params.id },
    });
});
export const kitchen = onDocumentCreated("orders/{id}", async () => {
  await getMessaging().send({
    topic: "staff-orders",
    notification: { title: "ScanDine", body: "New kitchen ticket" },
  });
});
export const payment = onCall(
  { secrets: ["RAZORPAY_ID", "RAZORPAY_SECRET"] },
  async ({ auth, data }) => {
    const ref = db.doc("orders/" + id(data.id)),
      d = (await ref.get()).data();
    check(
      auth &&
        d?.ownerUid === auth.uid &&
        d.paymentStatus === "Unpaid" &&
        d.status !== "Cancelled",
    );
    const key = process.env.RAZORPAY_ID,
      secret = process.env.RAZORPAY_SECRET;
    check(key.startsWith("rzp_test_"));
    async function api(path: string, payload?: object) {
      const res = await fetch("https://api.razorpay.com/v1/" + path, {
        method: payload ? "POST" : "GET",
        headers: {
          Authorization:
            "Basic " + Buffer.from(key + ":" + secret).toString("base64"),
          "Content-Type": "application/json",
        },
        body: JSON.stringify(payload),
      });
      check(res.ok, "Payment provider unavailable");
      return (await res.json()) as any;
    }
    const amount = money(d.total) * 100;
    if (!data.paymentId) {
      let order = d.gatewayId;
      if (!order) {
        const created = await api("orders", {
          amount,
          currency: "INR",
          receipt: ref.id,
        });
        order = await db.runTransaction(async (t) => {
          const current = await t.get(ref);
          check(
            current.get("status") !== "Cancelled" &&
              current.get("paymentStatus") === "Unpaid",
          );
          if (current.get("gatewayId")) return current.get("gatewayId");
          t.update(ref, { gatewayId: created.id });
          return created.id;
        });
      }
      return {
        key,
        amount,
        order_id: order,
        currency: "INR",
        name: "ScanDine",
      };
    }
    const pid = id(data.paymentId);
    check(
      d.gatewayId &&
        /^[a-zA-Z0-9_]+$/.test(pid) &&
        /^[a-f0-9]{64}$/.test(data.signature),
    );
    check(
      timingSafeEqual(
        createHmac("sha256", secret)
          .update(d.gatewayId + "|" + pid)
          .digest(),
        Buffer.from(data.signature, "hex"),
      ),
    );
    const p = await api("payments/" + pid);
    check(
      p.order_id === d.gatewayId &&
        p.status === "captured" &&
        p.currency === "INR" &&
        p.amount === amount,
    );
    await ref.update({
      paymentStatus: "Paid",
      paymentMethod: "Razorpay test",
      paymentId: pid,
    });
    return true;
  },
);
