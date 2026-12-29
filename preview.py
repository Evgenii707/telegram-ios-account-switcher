#!/usr/bin/env python3
"""Build the account-switching preview with Telegram's own simulator target."""
import argparse
import filecmp
import json
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile
import time
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent
UPSTREAM = "https://github.com/TelegramMessenger/Telegram-iOS.git"
REVISION = "4334a025cfdfcbf10ed5d98d5f07914797e7c19f"
BUNDLE = "org.telegaconcept.Preview"
CACHE = Path.home() / "Library/Caches/TelegramAccountSwitch" / REVISION[:8]
WORK = Path(os.environ.get("TELEGA_PREVIEW_DIR", CACHE)).expanduser().resolve()


def run(*args):
    subprocess.run(args, cwd=WORK, check=True)


def prepare():
    WORK.mkdir(parents=True, exist_ok=True)
    if not (WORK / ".git").is_dir():
        if any(WORK.iterdir()):
            sys.exit(f"Expected an empty cache directory at {WORK}")
        run("git", "init", "-q")
        run("git", "remote", "add", "origin", UPSTREAM)
    remote = subprocess.check_output(["git", "config", "remote.origin.url"], cwd=WORK, text=True)
    if remote.strip() != UPSTREAM:
        sys.exit(f"Unexpected Git remote in {WORK}")
    head = subprocess.run(["git", "rev-parse", "--verify", "--quiet", "HEAD"],
                          cwd=WORK, capture_output=True, text=True)
    if head.returncode:
        run("git", "fetch", "--depth=1", "origin", REVISION)
        run("git", "checkout", "--detach", REVISION)
    elif head.stdout.strip() != REVISION:
        sys.exit(f"Expected Telegram-iOS {REVISION} in {WORK}")

    run("git", "submodule", "update", "--init", "--recursive", "--depth=1",
        "--filter=blob:none", "--jobs=6")
    patch = ROOT / "Source/Integration.patch"
    applied = subprocess.run(["git", "apply", "--check", "--reverse", patch],
                             cwd=WORK, stderr=subprocess.DEVNULL)
    if applied.returncode:
        run("git", "apply", patch)

    core = WORK / "submodules/TelegramCore/Sources"
    files = {
        "Source/AccountSwitchTransition.swift": WORK / "submodules/TelegramUI/Sources",
        "Preview/OfflinePreview.swift": core / "Account",
        "Preview/PreviewDialogs.swift": core / "Account",
        "Preview/PreviewNews.swift": core / "Account",
        "Preview/PreviewNetworkEngine.swift": core / "Network",
        "Preview/preview-configuration.json": WORK / "build-system",
        "Preview/Avatars/*": WORK / "Telegram/PreviewAvatars",
        "Preview/News/*": WORK / "Telegram/PreviewNews",
    }
    for pattern, folder in files.items():
        folder.mkdir(parents=True, exist_ok=True)
        for src in ROOT.glob(pattern):
            if src.is_file() and not src.name.startswith("."):
                dest = folder / src.name
                if not dest.exists() or not filecmp.cmp(src, dest, shallow=False):
                    shutil.copyfile(src, dest)
    print(f"Prepared {WORK}", flush=True)


def simulator(requested):
    raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"])
    phones = [device for runtime, devices in json.loads(raw)["devices"].items()
              if ".iOS-" in runtime for device in devices
              if "iPhone" in device.get("deviceTypeIdentifier", "")]
    if requested:
        phones = [d for d in phones if d["udid"].lower() == requested.lower()]
    else:
        phones = [d for d in phones if d["state"] == "Booted"]
    if len(phones) != 1:
        sys.exit("Open one iPhone simulator or pass --udid from 'xcrun simctl list devices available'.")
    return phones[0]["udid"]


def build():
    number = str(int(time.time()))
    run(sys.executable, "-u", "build-system/Make/Make.py", "--overrideXcodeVersion",
        f"--cacheDir={Path.home() / 'telegram-bazel-cache'}", "build",
        "--configurationPath=build-system/preview-configuration.json",
        "--xcodeManagedCodesigning", "--configuration=debug_sim_arm64",
        f"--buildNumber={number}", "--simulatorPreview")

    # bazel-bin can point at the host config after a multi-platform build.
    archives = [WORK / "bazel-bin/Telegram/Telegram.ipa"]
    archives.extend(WORK.glob("bazel-out/ios_sim_arm64-*/bin/Telegram/Telegram.ipa"))
    for archive in archives:
        if archive.is_file():
            with ZipFile(archive) as ipa:
                info = plistlib.loads(ipa.read("Payload/Telegram.app/Info.plist"))
            if (info.get("CFBundleIdentifier") == BUNDLE
                    and info.get("DTPlatformName") == "iphonesimulator"
                    and info.get("CFBundleVersion") == number):
                return archive
    sys.exit("Could not verify the new Telega Preview simulator build.")


def verify_install(app, udid):
    # Simulator can keep a previous framework even when the app build number changes.
    path = subprocess.check_output(
        ["xcrun", "simctl", "get_app_container", udid, BUNDLE, "app"], text=True)
    installed = Path(path.strip()).resolve()
    if installed.name != app.name or plistlib.loads(
            (installed / "Info.plist").read_bytes()).get("CFBundleIdentifier") != BUNDLE:
        sys.exit("Unexpected simulator app container.")

    def matches():
        for name in ("TelegramUIFramework", "TelegramCoreFramework"):
            binary = Path("Frameworks") / f"{name}.framework" / name
            if not filecmp.cmp(app / binary, installed / binary, shallow=False):
                return False
        return True

    if not matches():
        # Refresh only the preview bundle. Its data lives in a separate container.
        subprocess.run(["xcrun", "simctl", "terminate", udid, BUNDLE], stderr=subprocess.DEVNULL)
        run("ditto", app, installed)
        # Bazel gives successive archives identical timestamps, even when bytes differ.
        filecmp.clear_cache()
        if not matches():
            sys.exit("Simulator kept an older preview build.")


def launch(archive, udid):
    run("xcrun", "simctl", "bootstatus", udid, "-b")
    with tempfile.TemporaryDirectory() as folder:
        run("unzip", "-q", archive, "-d", folder)
        app = Path(folder) / "Payload/Telegram.app"
        run("plutil", "-replace", "CFBundleDisplayName", "-string", "Telega Preview",
            app / "Info.plist")
        run("xcrun", "simctl", "install", udid, app)
        verify_install(app, udid)
    run("xcrun", "simctl", "launch", "--terminate-running-process", udid, BUNDLE)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--udid", help="target iPhone simulator UUID")
    parser.add_argument("--prepare-only", action="store_true", help="only prepare the source tree")
    args = parser.parse_args()
    if not args.prepare_only:
        udid = simulator(args.udid)
    prepare()
    if not args.prepare_only:
        launch(build(), udid)


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as exc:
        sys.exit(f"Command failed ({exc.returncode}) — {' '.join(map(str, exc.cmd))}")
