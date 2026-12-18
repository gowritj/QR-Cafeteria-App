const { test } = require("node:test");
const assert = require("node:assert/strict");
const { createOrder } = require("./lib/index");
const db = require("firebase-admin/firestore").getFirestore();
function fixture() {
  const data = new Map([
    ["tables/12", { active: true }],
    [
      "products/rice",
      {
        price: 100,
        categoryId: "lunch",
        name: "Rice",
        addOns: [{ name: "Lime", price: 20 }],
        inStock: true,
      },
    ],
  ]);
  const coupon = {
    active: true,
    expiresAt: { toMillis: () => Date.now() + 60000 },
    type: "percent",
    value: 10,
    minCart: 200,
  };
  db.runTransaction = (fn) =>
    fn({
      get: async (r) =>
        r.path
          ? { data: () => data.get(r.path), get: (k) => data.get(r.path)?.[k] }
          : { docs: [{ data: () => coupon }] },
      set: (r, v) => data.set(r.path, v),
      create: (r, v) => data.set(r.path, v),
    });
  const request = {
    id: "test-order",
    tableId: "12",
    expectedTotal: 238,
    couponCode: "SAVE",
    items: [{ productId: "rice", qty: 2, addOns: ["Lime"], note: "mild" }],
  };
  return {
    data,
    coupon,
    request,
    place: () => createOrder.run({ auth: { uid: "guest" }, data: request }),
  };
}
test("recalculates prices and assigns only one token per request", async () => {
  const { data, place, request } = fixture();
  await place();
  await place();
  const order = data.get("orders/test-order");
  assert.equal(order.total, 238);
  assert.equal(order.discount, 24);
  assert.equal(order.gst, 12);
  assert.equal(order.tokenNumber, "A-001");
  request.id = "another";
  await place();
  assert.equal(data.get("orders/another").tokenNumber, "A-002");
});
for (const [reason, change] of Object.entries({
  closed: (f) => f.data.set("config/pricing", { open: false }),
  "unknown table": (f) => (f.request.tableId = "13"),
  "price mismatch": (f) => (f.request.expectedTotal = 1),
  "out of stock": (f) => (f.data.get("products/rice").inStock = false),
  "expired coupon": (f) => (f.coupon.expiresAt = { toMillis: () => 0 }),
  "unknown extra": (f) => (f.request.items[0].addOns = ["Mint"]),
  "fractional quantity": (f) => (f.request.items[0].qty = 1.5),
}))
  test("rejects " + reason, async () => {
    const f = fixture();
    change(f);
    await assert.rejects(f.place);
    assert.equal(f.data.has("orders/test-order"), false);
  });
