# Buy Me a Coffee Founders Wall

Brick receives Buy Me a Coffee events in the Firebase function
`buyMeACoffeeWebhook`. Valid live support events create or update a public-safe
record in the Firestore `foundersWall` collection. The app listens to that
collection, so the wall updates without an app release.

## One-time setup

1. Make sure the Firebase project `brick-c8c21` is on a plan that supports
   Cloud Functions deployments.
2. In the Buy Me a Coffee creator dashboard, open **Integrations**, choose
   **New webhook**, and use this endpoint:

   ```text
   https://europe-west1-brick-c8c21.cloudfunctions.net/buyMeACoffeeWebhook
   ```

3. Subscribe to these events:
   - `donation.created`
   - `donation.refunded`
   - `membership.started`
   - `recurring_donation.started`
4. Save the webhook and copy its Signing Secret.
5. From the project root, store the secret and deploy:

   ```sh
   npm install --global firebase-tools@latest
   firebase login
   firebase use brick-c8c21
   firebase functions:secrets:set BMC_WEBHOOK_SECRET
   firebase deploy --only firestore:rules,functions:buyMeACoffeeWebhook
   ```

6. Return to the webhook details page and send a test event. Dashboard test
   events have `live_mode: false`; Brick records their delivery in
   `_webhookEvents` but deliberately does not put fake supporters on the wall.
   A real support transaction updates the wall.

## Firestore collections

- `foundersWall`: public read-only supporter display records.
- `_buyMeACoffeeSupport`: private transaction bookkeeping used for refunds and
  repeat support.
- `_webhookEvents`: private idempotency records used to make webhook retries
  safe.

The function does not store supporter email addresses, payment amounts, or
webhook payloads. Public names honor Buy Me a Coffee's anonymous name setting.
All client writes to the three collections are denied by `firestore.rules`.

## Manual wall entries

An administrator can also add a document to `foundersWall` in the Firebase
console. Use an auto-generated document ID and these fields:

| Field | Type | Example |
| --- | --- | --- |
| `displayName` | string | `Anonymous` |
| `active` | boolean | `true` |
| `coffeeCount` | number | `1` |
| `supportCount` | number | `1` |
| `source` | string | `manual` |
| `firstSupportedAt` | timestamp | current time |
| `lastSupportedAt` | timestamp | current time |

Set `active` to `false` to remove an entry from the app without deleting its
record.
