"use strict";

const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const test = require("node:test");
const {
  coffeeUnits,
  founderDocumentId,
  publicDisplayName,
  supportDocumentId,
  verifySignature,
} = require("../lib/buy_me_a_coffee");

test("verifies the exact raw webhook body", () => {
  const body = Buffer.from('{"event_id":1234}');
  const secret = "test-secret";
  const signature = crypto
    .createHmac("sha256", secret)
    .update(body)
    .digest("hex");

  assert.equal(verifySignature(body, signature, secret), true);
  assert.equal(verifySignature(Buffer.from("{}"), signature, secret), false);
});

test("keeps private supporters anonymous", () => {
  assert.equal(publicDisplayName({
    supporter_name: "Visible Name",
    supporter_name_type: "anonymous",
  }), "Anonymous");
});

test("uses stable hashed document IDs without exposing email", () => {
  const data = {supporter_email: "person@example.com", id: "support_1"};
  const founderId = founderDocumentId(data, "event_1");
  const supportId = supportDocumentId(data, "event_1");

  assert.equal(founderId, founderDocumentId(data, "event_2"));
  assert.equal(founderId.includes("person@example.com"), false);
  assert.equal(supportId.includes("support_1"), false);
});

test("normalizes invalid coffee counts", () => {
  assert.equal(coffeeUnits({coffee_count: 3}), 3);
  assert.equal(coffeeUnits({coffee_count: 0}), 1);
  assert.equal(coffeeUnits({coffee_count: "not-a-number"}), 1);
});
