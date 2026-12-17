"""Build the local Telegram Playground demo using Xcode 27 and launch it in Simulator."""
import json
import os
import sys
from pathlib import Path
import subprocess
import tempfile

here = Path(__file__).resolve().parent
project = here / "Telegram-iOS"
film = "--film" in sys.argv
cache = Path.home() / "Library/Caches/PhotoQuotes"
cache.mkdir(parents=True, exist_ok=True)
# Bazel's Apple tools require a workspace path without spaces.
work = cache / "workspace"
environment = dict(os.environ, DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer")
identifier = "local.PhotoQuotesDemo.TelegramQuickAttach"


def run(*args, **kwargs):
    return subprocess.run(args, env=environment, check=True, **kwargs)


def prepare():
    if " " in str(cache):
        raise SystemExit("Bazel requires a cache path without spaces. Set cache in run.py.")
    if not (project / "submodules/TelegramUI/Sources/PhotoQuoteSelection.swift").exists():
        raise SystemExit("Run bash setup.sh first.")
    work.mkdir(exist_ok=True)
    run("rsync", "-a", "--exclude=.git", str(project) + "/", str(work) + "/")
    if film:
        from Recording.hooks import stage
        stage(work)
    settings = json.loads((project / "build-system/appstore-configuration.json").read_text())
    settings["bundle_id"] = identifier
    (work / "photo-quote-config.json").write_text(json.dumps(settings))

    # The upstream build treats new Xcode 27 diagnostics as errors. Keep the
    # compatibility settings confined to the simulator's staging directory.
    for folder in ["submodules", "Telegram", "third-party"]:
        for path in (work / folder).rglob("BUILD"):
            source = path.read_text()
            updated = source.replace('"-warnings-as-errors",', '').replace('"-warnings-as-errors"', '')
            if path == work / "Telegram/BUILD":
                updated = updated.replace('minimum_os_version = "13.0"', 'minimum_os_version = "15.0"')
            if path == work / "submodules/LegacyComponents/BUILD":
                updated = updated.replace('"-Werror",', '"-Wno-error",')
            if source != updated:
                path.write_text(updated)
    rc = (project / ".bazelrc").read_text()
    developer = environment["DEVELOPER_DIR"]
    version = run("xcodebuild", "-version", capture_output=True, text=True).stdout.splitlines()
    xcode = version[0].split()[-1]
    build = version[1].split()[-1]
    components = (xcode.split(".") + ["0", "0"])[:3]
    full = ".".join(components + [build])
    (work / ".bazelrc").write_text(rc + f"""
build --repo_env=DEVELOPER_DIR={developer}
build --xcode_version={xcode}
build --action_env=XCODE_VERSION_OVERRIDE={full}
build --host_action_env=XCODE_VERSION_OVERRIDE={full}
build --keep_going
build --copt=-Wno-error
build --objccopt=-Wno-error
""")


def launch():
    devices = json.loads(run("xcrun", "simctl", "list", "devices", "available", "-j",
                             capture_output=True, text=True).stdout)["devices"]
    phone = next(d for group in devices.values() for d in group if d["name"] == "iPhone 17 Pro")
    device = phone["udid"]
    run("xcrun", "simctl", "bootstatus", device, "-b")
    with tempfile.TemporaryDirectory() as folder:
        run("ditto", "-x", "-k", work / "bazel-bin/Telegram/Telegram.ipa", folder)
        app = Path(folder) / "Payload/Telegram.app"
        # Bazel archives use the same 1980 timestamp for every build. Simulator
        # can reuse a previous framework when size and timestamp both match.
        for path in app.rglob("*"):
            if path.is_file() and not path.is_symlink():
                path.touch()
        run("xcrun", "simctl", "install", device, app)
        installed = Path(run("xcrun", "simctl", "get_app_container", device, identifier, "app",
                             capture_output=True, text=True).stdout.strip())
        framework = "Frameworks/TelegramUIFramework.framework/TelegramUIFramework"
        def ui_uuid(bundle):
            result = run("xcrun", "dwarfdump", "--uuid", bundle / framework, capture_output=True, text=True)
            return result.stdout.split()[1]
        if ui_uuid(installed) != ui_uuid(app):
            raise RuntimeError("Simulator kept the previous TelegramUI build")
    run("xcrun", "simctl", "launch", "--terminate-running-process", device, identifier, *(["-FilmPhotoQuote"] if film else []))
    hub = Path(environment["DEVELOPER_DIR"]).parent / "Applications/DeviceHub.app"
    run("open", hub) if hub.exists() else run("open", "-a", "Simulator")


if __name__ == "__main__":
    prepare()
    run("python3", "-u", "build-system/Make/Make.py", "--overrideXcodeVersion",
        f"--cacheDir={cache}/bazel", "build",
        "--configurationPath", work / "photo-quote-config.json", "--xcodeManagedCodesigning",
        "--disableProvisioningProfiles", "--disableExtensions",
        "--configuration=debug_sim_arm64", "--buildNumber=10000", cwd=work)
    launch()
