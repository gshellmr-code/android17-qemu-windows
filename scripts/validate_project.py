#!/usr/bin/env python3
"""Validate project metadata and clean-image packaging policy; does not boot Android."""
from __future__ import annotations

import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(f"ERROR: {message}")


def main() -> int:
    required = [
        ROOT / "README.md",
        ROOT / "LICENSE",
        ROOT / "docs/ARCHITECTURE.md",
        ROOT / "docs/BUILD-STATUS.md",
        ROOT / "config/default.json",
    ]
    for path in required:
        require(path.is_file(), f"required project file is missing: {path.relative_to(ROOT)}")

    config = json.loads((ROOT / "config/default.json").read_text(encoding="utf-8"))
    require(config.get("schema_version") == 1, "unsupported config schema_version")
    guest = config.get("guest", {})
    require(guest.get("architecture") == "x86_64", "guest architecture must be x86_64")
    require(isinstance(guest.get("memory_mib"), int) and guest["memory_mib"] >= 1024,
            "guest.memory_mib must be an integer >= 1024")
    require(isinstance(guest.get("vcpus"), int) and 1 <= guest["vcpus"] <= 8,
            "guest.vcpus must be between 1 and 8")
    accel = config.get("acceleration", {})
    require(accel.get("preferred") == "whpx", "WHPX must remain the preferred Windows accelerator")
    require(accel.get("fallback") == "tcg", "TCG fallback must remain configured")
    storage = config.get("storage", {})
    require(storage.get("format") == "qcow2" and storage.get("persistent") is True,
            "persistent qcow2 guest storage must be configured")
    policy = config.get("image_policy", {})
    require(policy.get("extra_apk_payloads") == "none", "extra APK payload policy must be none")
    require(policy.get("automatic_sideloading") is False, "automatic APK sideloading must be disabled")

    apk_files = [p.relative_to(ROOT) for p in ROOT.rglob("*.apk")
                 if ".git" not in p.parts and "venv" not in p.parts]
    require(not apk_files, f"APK files must not be committed: {apk_files}")

    print("Project metadata and clean-image policy: PASS")
    print("Android build, QEMU boot, WHPX, graphics, and installer: NOT TESTED by this validator")
    return 0


if __name__ == "__main__":
    sys.exit(main())
