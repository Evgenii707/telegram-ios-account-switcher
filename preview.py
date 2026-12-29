#!/usr/bin/env python3
"""Build the account-switching preview with Telegram's own simulator target."""
import argparse
import filecmp
import json
from pathlib import Path
import plistlib
import subprocess
import sys
import tempfile
import time
from zipfile import ZipFile

WORK = Path(__file__).resolve().parent
BUNDLE = "org.telegaconcept.Preview"


def run(*args):
    subprocess.run(args, cwd=WORK, check=True)


def prepare():
    if not (WORK / ".git").exists():
        sys.exit("Clone this repository with Git so its submodules can be downloaded.")
    run("git", "submodule", "update", "--init", "--recursive", "--depth=1",
        "--filter=blob:none", "--jobs=6")
    print(f"Dependencies ready in {WORK}", flush=True)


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
    parser.add_argument("--prepare-only", action="store_true", help="only fetch the Git submodules")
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
