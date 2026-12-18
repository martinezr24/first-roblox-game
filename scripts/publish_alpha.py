#!/usr/bin/env python3
"""Build both Duo Mosaic places and optionally publish their existing versions."""
import argparse
import getpass
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
import time
from urllib.error import HTTPError, URLError
from urllib.request import HTTPRedirectHandler, Request, build_opener

ROOT = Path(__file__).resolve().parents[1]
UNIVERSE_ID = 10789368410
PLACES = (
    ("arena.project.json", "MosaicArena.rbxl", 89464596905849),
    ("lobby.project.json", "MosaicIsland.rbxl", 131678120846277),
)
KEYCHAIN_SERVICE = "DuoMosaicAlphaPublish"
BUSY_RETRY_SECONDS = 120


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def verify_config():
    config = (ROOT / "src/server/Infrastructure/PlaceConfig.luau").read_text()
    expected = {
        "Launcher": '"Reserved"',
        "UniverseId": str(UNIVERSE_ID),
        "ArenaPlaceId": str(PLACES[0][2]),
        "LobbyPlaceId": str(PLACES[1][2]),
        "StudioUseTestDataStore": "false",
    }
    for name, value in expected.items():
        if not re.search(rf"^\s*{name}\s*=\s*{re.escape(value)}\s*,", config, re.M):
            raise RuntimeError(f"Unexpected production PlaceConfig value for {name}")


def build_places():
    for project, filename, _ in PLACES:
        subprocess.run(
            ["rojo", "build", project, "-o", filename], cwd=ROOT, check=True
        )


def stored_key():
    key = os.environ.get("ROBLOX_PUBLISH_API_KEY", "").strip()
    if key:
        return key, "ROBLOX_PUBLISH_API_KEY environment variable"
    if sys.platform == "darwin":
        from mac_keychain import Keychain
        key = Keychain(KEYCHAIN_SERVICE, getpass.getuser()).read()
        if key:
            return key.strip(), "macOS Keychain"
    return None, None


def read_key():
    key, source = stored_key()
    if key:
        print(f"Using publishing key from {source}.", flush=True)
        return key
    return getpass.getpass("Roblox publishing API key (hidden): ").strip()


def error_detail(error, key):
    try:
        body = error.read(8192).decode("utf-8", errors="replace")
    except (OSError, AttributeError):
        return "No response details provided."
    # Keep diagnostics useful without exposing the credential or terminal escapes.
    body = body.replace(key, "[redacted]") if key else body
    body = "".join(ch if ch.isprintable() else " " for ch in body)
    return body.strip()[:1800] or "No response details provided."


def verify_key(key, source):
    print(f"Checking publishing key from {source} ({len(key)} characters).", flush=True)
    if len(key) == 128:
        raise RuntimeError("The key is exactly 128 characters and was likely truncated by the macOS password prompt. Use --save-key instead.")
    request = Request(
        "https://apis.roblox.com/api-keys/v1/introspect",
        data=json.dumps({"apiKey": key}).encode("utf-8"),
        method="POST", headers={"Content-Type": "application/json", "Accept": "application/json"},
    )
    try:
        with build_opener(NoRedirect()).open(request, timeout=20) as response:
            result = json.load(response)
    except HTTPError as error:
        raise RuntimeError(f"Roblox key check failed (HTTP {error.code}).\nRoblox response: {error_detail(error, key)}") from None
    except (URLError, TimeoutError, ValueError):
        raise RuntimeError("Could not contact Roblox to verify the saved key.") from None
    if not isinstance(result, dict):
        raise RuntimeError("Unexpected key verification response.")
    print(f"Key enabled: {result.get('enabled', 'unknown')}")
    print(f"Key expired: {result.get('expired', 'unknown')}")
    access = False
    for scope in result.get("scopes", []):
        if scope.get("name") != "universe-places" or "write" not in scope.get("operations", []):
            continue
        targets = scope.get("universeIds", scope.get("universeId", []))
        if not isinstance(targets, list):
            targets = [targets]
        access = any(str(target) in (str(UNIVERSE_ID), "*") for target in targets)
        if access:
            break
    print(f"Duo Mosaic universe-places:write access: {'yes' if access else 'not confirmed'}")
    if result.get("enabled") is False or result.get("expired") is True or not access:
        raise RuntimeError("Check the saved key's status and Duo Mosaic publishing permission in Creator Dashboard.")
    print("Credential check completed. No places were published.")


def check_key():
    key, source = stored_key()
    if not key:
        raise RuntimeError("No stored publishing key found. Copy the current key and run --save-key.")
    verify_key(key, source)


def save_key():
    if sys.platform != "darwin":
        raise RuntimeError("Clipboard-to-Keychain setup is available on macOS.")
    from mac_keychain import Keychain
    key = subprocess.run(["pbpaste"], capture_output=True, text=True, check=True).stdout.strip()
    if not key or any(ch.isspace() for ch in key):
        raise RuntimeError("Copy only the API key using Roblox's Copy Key To Clipboard button, then try again.")
    verify_key(key, "clipboard")
    keychain = Keychain(KEYCHAIN_SERVICE, getpass.getuser())
    keychain.save(key)
    if keychain.read() != key:
        raise RuntimeError("Keychain read-back did not match the verified key.")
    print(f"Saved and verified the full key ({len(key)} characters) in macOS Keychain.")
    if os.environ.get("ROBLOX_PUBLISH_API_KEY", "").strip():
        print("An environment key overrides Keychain. Run: unset ROBLOX_PUBLISH_API_KEY")



def publish(filename, place_id, key, upload_path):
    url = (
        f"https://apis.roblox.com/universes/v1/{UNIVERSE_ID}/places/"
        f"{place_id}/versions?versionType=Published"
    )
    request = Request(
        url, data=upload_path.read_bytes(), method="POST",
        headers={"x-api-key": key, "Content-Type": "application/xml",
                 "Accept": "application/json"},
    )
    for attempt in range(2):
        print(f"Publishing {filename} to existing place {place_id}...", flush=True)
        try:
            with build_opener(NoRedirect()).open(request, timeout=120) as response:
                result = json.load(response)
            break
        except HTTPError as error:
            detail = error_detail(error, key)
            busy = error.code in (400, 409) and "server is busy and unable to process your upload request" in detail.lower()
            if busy and attempt == 0:
                print("Roblox rejected the upload because the place is busy. "
                      "Save any edits and close active Studio editing sessions for both places. "
                      f"Retrying this place in {BUSY_RETRY_SECONDS} seconds.", flush=True)
                time.sleep(BUSY_RETRY_SECONDS)
                continue
            raise RuntimeError(
                f"Roblox rejected {filename} (HTTP {error.code}).\n"
                f"Roblox response: {detail}"
            ) from None
        except (URLError, TimeoutError, ValueError):
            raise RuntimeError(
                f"Publish of {filename} could not be verified. Check its version "
                "history before retrying."
            ) from None
    version = result.get("versionNumber")
    if type(version) is not int or version <= 0:
        raise RuntimeError(f"No published version returned for {filename}. Check version history.")
    print(f"Published {filename}, version {version}.", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_mutually_exclusive_group()
    actions.add_argument("--publish", action="store_true",
                        help="Publish both builds to the existing private alpha places.")
    actions.add_argument("--check-key", action="store_true",
                         help="Check the saved key with Roblox without building or publishing.")
    actions.add_argument("--save-key", action="store_true",
                         help="Verify the copied Roblox key and save it to macOS Keychain.")
    args = parser.parse_args()
    if args.save_key:
        save_key()
        return
    if args.check_key:
        check_key()
        return
    verify_config()
    build_places()
    if not args.publish:
        print("Both builds ready. No network requests or publishing performed.")
        return
    key = read_key()
    if not key:
        raise RuntimeError("No publishing API key supplied.")
    # Rojo's Open Cloud uploader uses RBXLX with application/xml. Build both
    # payloads before sending either; retain the binary builds for Studio.
    with TemporaryDirectory(prefix="duo-mosaic-upload-") as directory:
        uploads = []
        for project, filename, place_id in PLACES:
            path = Path(directory) / Path(filename).with_suffix(".rbxlx").name
            subprocess.run(["rojo", "build", project, "-o", str(path)], cwd=ROOT, check=True)
            uploads.append((filename, place_id, path))
        for filename, place_id, path in uploads:
            publish(filename, place_id, key, path)
    print("Both existing places updated. Audience settings were not changed.")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, subprocess.CalledProcessError) as error:
        print(f"Stopped: {error}", file=sys.stderr)
        if "--publish" in sys.argv:
            print("If publishing started, check both place versions before retrying.", file=sys.stderr)
        sys.exit(1)
    except KeyboardInterrupt:
        print("\nStopped. Check both place versions before retrying.", file=sys.stderr)
        sys.exit(130)
