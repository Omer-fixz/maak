const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

/**
 * @param {number} lat1
 * @param {number} lon1
 * @param {number} lat2
 * @param {number} lon2
 * @returns {number} distance in meters
 */
function haversineMeters(lat1, lon1, lat2, lon2) {
  const toRad = (d) => (d * Math.PI) / 180;
  const R = 6371000;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) *
      Math.cos(toRad(lat2)) *
      Math.sin(dLon / 2) *
      Math.sin(dLon / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c;
}

/**
 * Callable: marks an order delivered only if the authenticated agent is assigned
 * and their reported GPS is within 200m of the stored destination coordinates.
 *
 * Client payload:
 * { orderId: string, agentLat: number, agentLng: number }
 */
exports.markOrderDelivered = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Sign in required.");
  }
  const uid = context.auth.uid;
  const orderId = data && data.orderId;
  const agentLat = data && data.agentLat;
  const agentLng = data && data.agentLng;

  if (typeof orderId !== "string" || orderId.length < 20) {
    throw new functions.https.HttpsError("invalid-argument", "Invalid orderId.");
  }
  if (typeof agentLat !== "number" || typeof agentLng !== "number") {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "agentLat and agentLng are required.",
    );
  }

  const ref = db.collection("orders").doc(orderId);
  const snap = await ref.get();
  if (!snap.exists) {
    throw new functions.https.HttpsError("not-found", "Order not found.");
  }
  const order = snap.data();
  if (order.agentId !== uid) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "Only the assigned agent can complete this order.",
    );
  }
  if (order.status === "delivered") {
    return { ok: true, already: true };
  }

  const dest = order.destinationGeo || order.destination;
  if (!dest || typeof dest.latitude !== "number" || typeof dest.longitude !== "number") {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Order is missing destination coordinates.",
    );
  }

  const meters = haversineMeters(agentLat, agentLng, dest.latitude, dest.longitude);
  if (meters > 200) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      `Too far from destination (${Math.round(meters)}m > 200m).`,
    );
  }

  const now = admin.firestore.FieldValue.serverTimestamp();
  await ref.update({
    status: "delivered",
    deliveredAt: now,
    deliveryAgentLocation: new admin.firestore.GeoPoint(agentLat, agentLng),
    deliveryDistanceMeters: Math.round(meters),
  });

  return { ok: true, distanceMeters: Math.round(meters) };
});
