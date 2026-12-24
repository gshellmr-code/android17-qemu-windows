# Android 17 QEMU for Windows

A Windows-first desktop package for running a clean Android 17 x86_64 PC image in QEMU.

> **Project status: foundation / bring-up.** This repository does not yet contain a bootable Android image, QEMU binaries, firmware, or a Setup.exe. The initial work establishes the build contract and validation pipeline; a release will only be called usable after the image and Windows boot path have been tested.

## Product goal

The intended user flow is:

1. Download one Windows installer.
2. Install the application and its bundled runtime/assets.
3. Open the application.
4. Android 17 starts in a QEMU window with persistent storage.

The installer bundles the upstream ISO, Windows QEMU runtime, and a prepartitioned 64-GiB guest disk. The launcher configures QEMU automatically. On first launch, the upstream live environment opens; use its included PcInstaller once to install Android onto the attached disk. The launcher then tries the installed disk before the live ISO on later launches.

## Image policy

- Target: Android 17 / LineageOS 24.0, x86_64 PC target.
- No user-supplied, demo, or third-party APK payload is installed, copied into the package, or silently sideloaded.
- Android's own essential system applications remain part of the operating system; this policy does not mean removing Android's built-in system packages.
- The upstream default microG/F-Droid package set must be excluded from the clean build unless explicitly approved. The build pipeline will remove its manifest project before syncing sources.
- The virtual disk is persistent and is created/prepared by the build pipeline, not by the end user.
- No private Secure Boot signing key may be committed or placed in public Actions artifacts.

## Current implementation status

| Area | Status |
|---|---|
| Repository structure and build contract | In progress |
| Upstream Android 17 x86_64 source integration | Not implemented |
| Reproducible Android image artifact | Not implemented |
| Windows QEMU runtime bundle | Not implemented |
| WHPX / TCG Windows boot path | Not validated |
| Prebuilt Windows installer pipeline | Implemented in GitHub Actions; first run pending |
| End-to-end clean boot test | Not passed |

## Upstream

The Android base currently being evaluated is [CapivaOS Android device tree for x86_64](https://github.com/teamturnersolutions/CapivaOS-android_device_pc_x86_64), branch `lineage-24.0`.

The upstream README identifies the target as LineageOS 24.0 / Android 17 for x86_64 PCs. Its current QEMU test script is Linux/Bash-oriented and uses KVM, so it is not a Windows launcher. The upstream status table also says that the live ISO boots in QEMU/KVM while Android-after-install boot had not yet been validated. This project must not assume installed-disk boot works until independently tested.

## Development

The metadata validator remains separate. The prebuilt packaging workflow downloads and checksum-verifies the upstream ISO and Windows QEMU binary, prepares a guest disk from the upstream disk-layout script, runs a Windows QEMU TCG smoke/ISO boot attempt, and compiles Setup.exe. A headless runner cannot visually certify the Android desktop; WHPX must still be verified on a real Windows host.

See:
- [Architecture and implementation phases](docs/ARCHITECTURE.md)
- [Build and validation status](docs/BUILD-STATUS.md)

## Hardware target

The first Windows validation target is a modest Intel laptop (4 logical guest vCPUs at most, 4 GiB guest RAM by default, and Intel integrated graphics). The runtime must support a software-rendered fallback. WHPX acceleration and 3D graphics are optional capabilities until validated on actual Windows hardware.

## License

This repository's original project files are MIT licensed. Android, LineageOS, QEMU, firmware, and all upstream components retain their respective licenses. See [LICENSE](LICENSE).
