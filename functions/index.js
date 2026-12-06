"use strict";

const {initializeApp} = require("firebase-admin/app");
const {
  FieldValue,
  Timestamp,
  getFirestore,
} = require("firebase-admin/firestore");
const {defineSecret} = require("firebase-functions/params");
const {onRequest} = require("firebase-functions/v2/https");
const {
  CREATED_EVENT_TYPES,
  REFUNDED_EVENT_TYPES,
  coffeeUnits,
  eventDate,
  eventDocumentId,
  founderDocumentId,
  publicDisplayName,
  supportDocumentId,
  verifySignature,
} = require("./lib/buy_me_a_coffee");

initializeApp();

const webhookSecret = defineSecret("BMC_WEBHOOK_SECRET");

exports.buyMeACoffeeWebhook = onRequest(
  {
    region: "europe-west1",
    secrets: [webhookSecret],
    timeoutSeconds: 15,
  },
  async (request, response) => {
    if (request.method !== "POST") {
      response.set("Allow", "POST").status(405).send("Method not allowed");
      return;
    }

    const rawBody = request.rawBody;
    const signature = request.get("x-signature-sha256");
    if (!verifySignature(rawBody, signature, webhookSecret.value())) {
      response.status(401).send("Invalid signature");
      return;
    }

    let payload;
    try {
      payload = JSON.parse(rawBody.toString("utf8"));
    } catch (_) {
      response.status(400).send("Invalid JSON");
      return;
    }

    const eventId = idValue(payload.event_id);
    const eventType = textValue(payload.type);
    if (!eventId || !eventType || !isObject(payload.data)) {
      response.status(400).send("Incomplete webhook event");
      return;
    }

    try {
      let outcome;
      if (payload.live_mode !== true) {
        outcome = await recordIgnoredEvent(
          payload,
          "test-event",
        );
      } else if (CREATED_EVENT_TYPES.has(eventType)) {
        outcome = await recordSupport(payload);
      } else if (REFUNDED_EVENT_TYPES.has(eventType)) {
        outcome = await recordRefund(payload);
      } else {
        outcome = await recordIgnoredEvent(
          payload,
          "unsupported-event",
        );
      }

      response.status(200).json({received: true, outcome});
    } catch (error) {
      console.error("Buy Me a Coffee webhook processing failed", {
        eventId,
        eventType,
        error: error instanceof Error ? error.message : String(error),
      });
      response.status(500).send("Webhook processing failed");
    }
  },
);

async function recordSupport(payload) {
  const db = getFirestore();
  const eventId = idValue(payload.event_id);
  const eventType = textValue(payload.type);
  const data = payload.data;
  const founderId = founderDocumentId(data, eventId);
  const supportId = supportDocumentId(data, eventId);
  const eventRef = db.collection("_webhookEvents")
    .doc(eventDocumentId(eventId));
  const supportRef = db.collection("_buyMeACoffeeSupport").doc(supportId);
  const founderRef = db.collection("foundersWall").doc(founderId);
  const occurredAt = Timestamp.fromDate(eventDate(payload));
  const units = coffeeUnits(data);
  const displayName = publicDisplayName(data);

  return db.runTransaction(async (transaction) => {
    const [eventSnapshot, supportSnapshot, founderSnapshot] =
      await Promise.all([
        transaction.get(eventRef),
        transaction.get(supportRef),
        transaction.get(founderRef),
      ]);

    if (eventSnapshot.exists) return "duplicate-event";

    if (supportSnapshot.exists) {
      transaction.create(eventRef, eventRecord(payload, "duplicate-support"));
      return "duplicate-support";
    }

    const existing = founderSnapshot.data() || {};
    const supportCount = nonNegativeInteger(existing.supportCount) + 1;
    const totalCoffees = nonNegativeInteger(existing.coffeeCount) + units;
    const existingFirst = existing.firstSupportedAt;
    const existingLast = existing.lastSupportedAt;

    transaction.create(supportRef, {
      founderId,
      source: "buyMeACoffee",
      sourceEventType: eventType,
      coffeeCount: units,
      refunded: false,
      supportedAt: occurredAt,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    transaction.set(founderRef, {
      displayName,
      active: true,
      coffeeCount: totalCoffees,
      supportCount,
      source: "buyMeACoffee",
      firstSupportedAt: existingFirst || occurredAt,
      lastSupportedAt: latestTimestamp(existingLast, occurredAt),
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
    transaction.create(eventRef, eventRecord(payload, "support-recorded"));
    return "support-recorded";
  });
}

async function recordRefund(payload) {
  const db = getFirestore();
  const eventId = idValue(payload.event_id);
  const data = payload.data;
  const supportId = supportDocumentId(data, eventId);
  const eventRef = db.collection("_webhookEvents")
    .doc(eventDocumentId(eventId));
  const supportRef = db.collection("_buyMeACoffeeSupport").doc(supportId);

  return db.runTransaction(async (transaction) => {
    const [eventSnapshot, supportSnapshot] = await Promise.all([
      transaction.get(eventRef),
      transaction.get(supportRef),
    ]);
    if (eventSnapshot.exists) return "duplicate-event";

    if (!supportSnapshot.exists) {
      transaction.create(
        eventRef,
        eventRecord(payload, "refund-without-known-support"),
      );
      return "refund-without-known-support";
    }

    const support = supportSnapshot.data();
    if (support.refunded === true) {
      transaction.create(eventRef, eventRecord(payload, "duplicate-refund"));
      return "duplicate-refund";
    }

    const founderRef = db.collection("foundersWall").doc(support.founderId);
    const founderSnapshot = await transaction.get(founderRef);
    const founder = founderSnapshot.data() || {};
    const nextSupportCount = Math.max(
      0,
      nonNegativeInteger(founder.supportCount) - 1,
    );
    const nextCoffeeCount = Math.max(
      0,
      nonNegativeInteger(founder.coffeeCount) -
        nonNegativeInteger(support.coffeeCount),
    );

    transaction.update(supportRef, {
      refunded: true,
      refundedAt: Timestamp.fromDate(eventDate(payload)),
      updatedAt: FieldValue.serverTimestamp(),
    });
    if (founderSnapshot.exists) {
      transaction.update(founderRef, {
        active: nextSupportCount > 0,
        supportCount: nextSupportCount,
        coffeeCount: nextCoffeeCount,
        updatedAt: FieldValue.serverTimestamp(),
      });
    }
    transaction.create(eventRef, eventRecord(payload, "refund-recorded"));
    return "refund-recorded";
  });
}

async function recordIgnoredEvent(payload, outcome) {
  const db = getFirestore();
  const eventRef = db.collection("_webhookEvents")
    .doc(eventDocumentId(payload.event_id));

  return db.runTransaction(async (transaction) => {
    const eventSnapshot = await transaction.get(eventRef);
    if (eventSnapshot.exists) return "duplicate-event";
    transaction.create(eventRef, eventRecord(payload, outcome));
    return outcome;
  });
}

function eventRecord(payload, outcome) {
  return {
    source: "buyMeACoffee",
    eventType: textValue(payload.type),
    liveMode: payload.live_mode === true,
    outcome,
    processedAt: FieldValue.serverTimestamp(),
  };
}

function latestTimestamp(existing, candidate) {
  if (existing instanceof Timestamp && existing.toMillis() > candidate.toMillis()) {
    return existing;
  }
  return candidate;
}

function nonNegativeInteger(value) {
  const parsed = Number(value);
  if (!Number.isFinite(parsed)) return 0;
  return Math.max(0, Math.floor(parsed));
}

function textValue(value) {
  return typeof value === "string" ? value.trim() : "";
}

function idValue(value) {
  if (typeof value === "string") return value.trim();
  if (typeof value === "number" && Number.isFinite(value)) {
    return String(value);
  }
  return "";
}

function isObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}
