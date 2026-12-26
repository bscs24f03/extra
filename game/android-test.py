"""Install and exercise the Week 3 debug APK on explicitly selected devices."""
import argparse
import os
import re
import subprocess
import time
from pathlib import Path

GAME = Path(__file__).resolve().parent
APK = GAME / "builds/MiniBattle-debug.apk"
ADB = Path(os.environ.get("ANDROID_HOME", Path.home() / "Android/Sdk")) / "platform-tools/adb"
PACKAGE = "org.bscs24f03.minibattle"


def run(serial, *args):
    return subprocess.check_output(
        [str(ADB), "-s", serial, *args], text=True, timeout=150
    ).strip()


def test(serial, emulator):
    def shell(*args):
        return run(serial, "shell", *args)

    virtual = shell("getprop", "ro.kernel.qemu") == "1" or serial.startswith("emulator-")
    if virtual != emulator:
        raise RuntimeError("Use --emulator only for a virtual device")
    print(shell("getprop", "ro.product.model"), "Android", shell("getprop", "ro.build.version.release"))
    print(shell("wm", "size"))
    print(run(serial, "install", "--no-incremental", "-r", str(APK)))
    component = shell("cmd", "package", "resolve-activity", "--brief", PACKAGE).splitlines()[-1]
    if not component.startswith(PACKAGE + "/"):
        raise RuntimeError("Launcher activity unavailable")
    shell("am", "force-stop", PACKAGE)
    shell("am", "start", "-W", "-n", component)
    pid = shell("pidof", PACKAGE)
    if not pid.isdecimal():
        raise RuntimeError("No app process")

    def await_event(pattern):
        deadline = time.monotonic() + 60
        while time.monotonic() < deadline:
            if shell("pidof", PACKAGE) != pid:
                raise RuntimeError("App restarted or exited")
            logs = run(serial, "logcat", "-d", "--pid=" + pid, "-s", "godot:I")
            if "ERROR:" in logs:
                raise RuntimeError("Godot reported a runtime error. Check adb logcat -s godot:I")
            match = re.search(pattern, logs)
            if match:
                return match
            time.sleep(1)
        raise RuntimeError("Missing event " + pattern)

    for phase in ("launch", "resume"):
        if phase == "resume":
            shell("input", "keyevent", "KEYCODE_HOME")
            await_event("MB_PAUSE")
            time.sleep(2)
            shell("am", "start", "-W", "-n", component)
        sample = await_event(r"MB_SAMPLE " + phase + r" (\d+) (\d+) ([\d.]+) (true|false)")
        width, height, fps, floor = sample.groups()
        print(phase, width + "x" + height, fps, "FPS", "floor=" + floor)
        if int(width) <= int(height) or float(fps) <= 0 or floor != "true":
            raise RuntimeError("Landscape, rendering or collision check failed")
    print("PASS", "emulator" if emulator else "phone")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator", action="store_true")
    parser.add_argument("serials", nargs="+")
    args = parser.parse_args()
    expected = 1 if args.emulator else 2
    if len(args.serials) != expected or len(set(args.serials)) != expected:
        parser.error("Select two distinct phones or one --emulator")
    for device in args.serials:
        test(device, args.emulator)
