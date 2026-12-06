"use strict";

const crypto = require("node:crypto");

const endpoint = process.env.BMC_WEBHOOK_URL ||
  "http://127.0.0.1:5001/brick-c8c21/europe-west1/buyMeACoffeeWebhook";
const secret = process.env.BMC_WEBHOOK_SECRET || "local-test-secret";

const body = JSON.stringify({
  event_id: 987654321,
  type: "donation.created",
  live_mode: true,
  created: Math.floor(Date.now() / 1000),
  attempt: 1,
  data: {
    id: "local_support_1",
    transaction_id: "local_transaction_1",
    supporter_id: "local_supporter_1",
    supporter_name: "Local Test Supporter",
    supporter_name_type: "name",
    coffee_count: 2,
    created_at: new Date().toISOString(),
  },
});
const signature = crypto
  .createHmac("sha256", secret)
  .update(body)
  .digest("hex");

async function main() {
  const response = await fetch(endpoint, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-signature-sha256": signature,
    },
    body,
  });
  const responseBody = await response.text();

  if (!response.ok) {
    throw new Error(`Webhook returned ${response.status}: ${responseBody}`);
  }

  const result = JSON.parse(responseBody);
  if (result.outcome !== "support-recorded") {
    throw new Error(`Unexpected webhook outcome: ${result.outcome}`);
  }

  console.log("signed webhook recorded a supporter");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
