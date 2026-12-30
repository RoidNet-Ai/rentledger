#!/usr/bin/env python3
"""Tap by visible text / screenshot helper for the emulator proof."""
import subprocess
import sys
import time
import xml.etree.ElementTree as ET


def dump():
    subprocess.run(
        ["adb", "shell", "uiautomator", "dump", "/sdcard/ui.xml"],
        capture_output=True,
    )
    out = subprocess.run(
        ["adb", "exec-out", "cat", "/sdcard/ui.xml"], capture_output=True
    ).stdout
    return out.decode("utf-8", "replace")


def tap_text(text, tries=8):
    for _ in range(tries):
        xml = dump()
        try:
            root = ET.fromstring(xml)
        except Exception:
            root = None
        if root is not None:
            nodes = list(root.iter("node"))
            def rank(n):
                exact = (n.get("text") or "").strip().lower() == text.lower() or (n.get("content-desc") or "").strip().lower() == text.lower()
                return (0 if exact else 1, 0 if n.get("clickable") == "true" else 1)
            nodes.sort(key=rank)
            for n in nodes:
                label = (n.get("text") or "") + " " + (n.get("content-desc") or "")
                if text.lower() in label.lower():
                    b = n.get("bounds", "").replace("][", ",").strip("[]").split(",")
                    if len(b) == 4:
                        x = (int(b[0]) + int(b[2])) // 2
                        y = (int(b[1]) + int(b[3])) // 2
                        print(f"TAP {text!r} at {x},{y} label={label.strip()!r}")
                        subprocess.run(["adb", "shell", "input", "tap", str(x), str(y)])
                        time.sleep(3)
                        return True
        time.sleep(2)
    print(f"TAP_MISS {text!r}")
    return False


def shot(name):
    subprocess.run(["adb", "shell", "screencap", "-p", f"/sdcard/{name}.png"])
    subprocess.run(["adb", "pull", f"/sdcard/{name}.png", f"{name}.png"],
                   capture_output=True)
    print(f"SHOT {name}")


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "tap":
        tap_text(sys.argv[2])
    elif cmd == "shot":
        shot(sys.argv[2])
    elif cmd == "dump":
        print(dump()[:8000])
