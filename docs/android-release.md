# Build Brick for Google Play from a phone

[Run Brick signed AAB](https://github.com/mistergaramuchi/brick/actions/workflows/brick-aab.yml) in your phone browser. Use **Desktop site** if GitHub hides the controls. Builds are manual. Nothing is submitted to Google Play.

## One-time setup

Use the **existing** upload keystore for `com.almondapps.brick`. A public certificate, an APK and a Play app signing certificate cannot replace it. If the file exists only on your Mac, do the initial setup there. Subsequent builds need only your phone.

1. In [Settings → Environments](https://github.com/mistergaramuchi/brick/settings/environments), create or open **brick-play**. Under **Deployment branches and tags**, choose **Selected branches and tags** and allow only the **branch** `main`. Restrict who can push to both `main` and `codex/brick-release-readiness`. The workflow on main runs the latest code from the release branch. Only run it after reviewing changes on that branch.
2. In **Environment secrets**, add the five values below. Keep passwords and the keystore out of Git, chat, workflow inputs and issues. GitHub masks secret values and does not let you view them again.
3. Recommended for the first build and after a key reset, set the **environment variable** `BRICK_UPLOAD_SHA256` to the SHA-256 fingerprint in **Play Console → Brick → App integrity → App signing → Upload key certificate**. Colons are accepted. With this value set, a different certificate stops the build before signing. Otherwise compare the SHA-256 in the run summary with Play before using the AAB.

| Environment secret | Value |
| --- | --- |
| `BRICK_KEYSTORE_BASE64` | Base64 of the existing binary keystore, with no prefix. |
| `BRICK_STORE_PASSWORD` | Existing `storePassword` from your local `android/key.properties`. |
| `BRICK_KEY_ALIAS` | Existing `keyAlias`. |
| `BRICK_KEY_PASSWORD` | Existing `keyPassword`. Enter it even if it matches the store password. |
| `BRICK_DOWNLOAD_PASSWORD` | A separate, random password of at least 16 characters from a password manager. Keep it to extract the download. |

**On a phone** if the keystore is already available, download [keystore-offline.html](https://github.com/mistergaramuchi/brick/blob/codex/brick-release-readiness/docs/keystore-offline.html) using GitHub's **Download raw file**. Open the saved HTML file locally in a browser. You can disconnect first. Select your keystore and copy the result into the GitHub environment secret. Clear the clipboard afterwards. Base64 is reversible. Never use an online conversion site.

**On a Mac** you can copy the Base64 straight to your clipboard with the following command, replacing the path with the existing `storeFile`. Relative paths in Brick's key.properties start at `android/app`.

```bash
base64 < "/absolute/path/to/your/existing-upload.jks" | tr -d '\n' | pbcopy
```

After pasting into GitHub, run `pbcopy < /dev/null`. Keep your original keystore backed up securely. If it is missing, recover it or use Play's upload key recovery process before building.

## Every build

1. Open **Play Console → Brick → Test and release → App bundle explorer**. Find the highest numeric version code across uploads. Check all tracks, including drafts. Enter 0 only if no previous version exists.
2. Open [Actions → Brick signed AAB](https://github.com/mistergaramuchi/brick/actions/workflows/brick-aab.yml), select **Run workflow**, leave the branch on **main**, enter that highest code and run. The build adds one. It does not query Play or reserve a version code. Do not reuse the same input after uploading.
3. After the run succeeds, tap the download in the run summary or under **Artifacts** within three days. The signed bundle is inside an AES-256 encrypted ZIP. Extract it locally using an AES-capable ZIP app and your download password. Upload only the extracted `Brick-<code>.aab` when you choose to release. The public repository exposes encrypted artifact bytes, version numbers, certificate fingerprints and build logs.
4. Check the upload certificate against Play. The normal app version name still comes from `pubspec.yaml`. The workflow verifies the AAB signature, selected certificate, package, version code and non-debuggable manifest, and runs Flutter analysis and tests. It never creates or replaces signing keys.
