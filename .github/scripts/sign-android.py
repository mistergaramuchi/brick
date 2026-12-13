"""Sign Brick with its existing upload key, then verify the output."""
import base64
import binascii
import hashlib
import os
from pathlib import Path
import ssl
import subprocess
import tempfile
import xml.etree.ElementTree as ET


def fail(message):
    raise SystemExit(f"::error::{message}")


def take(name):
    value = os.environ.pop(name, "")
    if not value:
        fail(f"Missing {name}. Check the brick-play Actions secrets.")
    return value


def as_property(value):
    # java.util.Properties.load(InputStream) understands escaped UTF-16 units.
    data = value.encode("utf-16-be")
    return "".join("\\u" + data[n:n + 2].hex() for n in range(0, len(data), 2))


def verify_bundle(bundle, code, cert_der, tool):
    report = subprocess.check_output(
        ["jarsigner", "-J-Duser.language=en", "-J-Duser.country=US",
         "-verify", str(bundle)], text=True
    )
    if "jar verified." not in report.splitlines() or "unsigned entries" in report:
        fail("Missing or incomplete AAB signature.")
    signed_cert = subprocess.check_output(
        ["keytool", "-printcert", "-rfc", "-jarfile", str(bundle)], text=True
    )
    begin, end = "-----BEGIN CERTIFICATE-----", "-----END CERTIFICATE-----"
    if begin not in signed_cert or end not in signed_cert:
        fail("The signed bundle is missing a certificate.")
    pem = signed_cert[signed_cert.index(begin):signed_cert.index(end) + len(end)]
    if ssl.PEM_cert_to_DER_cert(pem) != cert_der:
        fail("The bundle does not match the selected upload certificate.")
    command = ["java", "-jar", str(tool)]
    subprocess.run(command + ["validate", f"--bundle={bundle}"], check=True,
                   stdout=subprocess.DEVNULL)
    manifest = ET.fromstring(subprocess.check_output(
        command + ["dump", "manifest", f"--bundle={bundle}", "--module=base"]
    ))
    android = "{http://schemas.android.com/apk/res/android}"
    if (manifest.get("package") != "com.almondapps.brick" or
            manifest.get(android + "versionCode") != code):
        fail("Unexpected package name or version code.")
    app = manifest.find("application")
    if app is None or app.get(android + "debuggable", "false") != "false":
        fail("Expected a non-debuggable release bundle.")


def main():
    os.umask(0o077)
    temp = Path(os.environ["RUNNER_TEMP"])
    code = os.environ["BRICK_CODE"]
    properties = Path("android/key.properties")
    if properties.exists() or properties.is_symlink():
        fail("Expected a clean runner without android/key.properties.")
    alias = take("BRICK_KEY_ALIAS")
    store_password = take("BRICK_STORE_PASSWORD")
    key_password = take("BRICK_KEY_PASSWORD")
    raw = take("BRICK_KEYSTORE_BASE64")
    try:
        keystore = base64.b64decode("".join(raw.split()), validate=True)
    except (ValueError, binascii.Error):
        fail("BRICK_KEYSTORE_BASE64 needs the base64 text of the existing keystore.")
    with tempfile.TemporaryDirectory(dir=temp) as folder:
        key = Path(folder) / "upload.jks"
        key.write_bytes(keystore)
        cert = subprocess.run(
            ["keytool", "-exportcert", "-keystore", str(key), "-alias", alias,
             "-storepass:env", "STORE_PASS"],
            env={**os.environ, "STORE_PASS": store_password}, capture_output=True
        )
        if cert.returncode or not cert.stdout:
            fail("Cannot read the upload certificate. Check the keystore, store password and alias.")
        digest = hashlib.sha256(cert.stdout).hexdigest().upper()
        expected = os.environ.get("BRICK_UPLOAD_SHA256", "").replace(":", "").strip().upper()
        if expected and digest != expected:
            fail("The keystore does not match the configured Play upload certificate.")
        if alias.lower() == "androiddebugkey":
            fail("The Android debug key cannot be used as the upload key.")
        try:
            with properties.open("x", encoding="ascii") as config:
                for name, value in {"storeFile": str(key), "keyAlias": alias,
                                    "storePassword": store_password, "keyPassword": key_password}.items():
                    config.write(f"{name}={as_property(value)}\n")
            subprocess.run(["flutter", "build", "appbundle", "--release", "--no-pub",
                            f"--build-number={code}"], check=True)
        finally:
            properties.unlink(missing_ok=True)
    bundle = Path("build/app/outputs/bundle/release/app-release.aab")
    verify_bundle(bundle, code, cert.stdout, temp / "bundletool.jar")
    target = temp / f"Brick-{code}.aab"
    bundle.replace(target)
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
        summary.write(f"### Brick · Android release\n\nPackage `com.almondapps.brick` · Version code **{code}**\n\n")
        summary.write(f"Upload certificate SHA-256 `{digest}`\n\n")
        with target.open("rb") as data:
            summary.write(f"AAB SHA-256 `{hashlib.file_digest(data, 'sha256').hexdigest()}`\n\n")


if __name__ == "__main__":
    main()
