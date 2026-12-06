"use strict";

const crypto = require("crypto");

const CREATED_EVENT_TYPES = new Set([
  "donation.created",
  "membership.started",
  "recurring_donation.started",
  "support.created",
  "support_created",
]);

const REFUNDED_EVENT_TYPES = new Set([
  "donation.refunded",
  "support.refunded",
  "support_refunded",
]);

function verifySignature(rawBody, signatureHeader, secret) {
  if (!Buffer.isBuffer(rawBody) || !secret || !signatureHeader) return false;

  const supplied = String(signatureHeader)
    .trim()
    .replace(/^sha256=/i, "")
    .toLowerCase();
  if (!/^[a-f0-9]{64}$/.test(supplied)) return false;

  const expected = crypto
    .createHmac("sha256", secret)
    .update(rawBody)
    .digest();
  const actual = Buffer.from(supplied, "hex");
  return actual.length === expected.length &&
    crypto.timingSafeEqual(actual, expected);
}

function hashValue(value) {
  return crypto.createHash("sha256").update(String(value)).digest("hex");
}

function eventDocumentId(eventId) {
  return `bmc_${hashValue(eventId)}`;
}

function founderDocumentId(data, eventId) {
  const stableIdentity = firstText(
    data.supporter_id,
    data.supporter_email && `email:${String(data.supporter_email).toLowerCase()}`,
    data.payer_email && `email:${String(data.payer_email).toLowerCase()}`,
    data.transaction_id && `transaction:${data.transaction_id}`,
    data.id && `support:${data.id}`,
    `event:${eventId}`,
  );
  return `supporter_${hashValue(stableIdentity)}`;
}

function supportDocumentId(data, eventId) {
  const stableIdentity = firstText(
    data.transaction_id,
    data.id,
    data.support_id,
    eventId,
  );
  return `support_${hashValue(stableIdentity)}`;
}

function publicDisplayName(data) {
  const nameType = String(data.supporter_name_type || "").toLowerCase();
  if (/anonymous|private|hidden/.test(nameType)) return "Anonymous";

  const rawName = firstText(data.supporter_name, data.name);
  if (!rawName || /^anonymous$/i.test(rawName.trim())) return "Anonymous";

  const sanitized = rawName
    .replace(/[\u0000-\u001f\u007f]/g, "")
    .replace(/\s+/g, " ")
    .trim();
  return sanitized ? sanitized.slice(0, 60) : "Anonymous";
}

function coffeeUnits(data) {
  const parsed = Number(data.coffee_count);
  if (!Number.isFinite(parsed)) return 1;
  return Math.max(1, Math.min(10000, Math.floor(parsed)));
}

function eventDate(payload) {
  const dataDate = Date.parse(payload.data && payload.data.created_at);
  if (Number.isFinite(dataDate)) return new Date(dataDate);

  const created = Number(payload.created);
  if (Number.isFinite(created)) {
    const millis = created < 100000000000 ? created * 1000 : created;
    const date = new Date(millis);
    if (!Number.isNaN(date.getTime())) return date;
  }

  return new Date();
}

function firstText(...values) {
  for (const value of values) {
    if (typeof value === "string" && value.trim()) return value.trim();
    if (typeof value === "number" && Number.isFinite(value)) {
      return String(value);
    }
  }
  return "";
}

module.exports = {
  CREATED_EVENT_TYPES,
  REFUNDED_EVENT_TYPES,
  coffeeUnits,
  eventDate,
  eventDocumentId,
  founderDocumentId,
  publicDisplayName,
  supportDocumentId,
  verifySignature,
};
