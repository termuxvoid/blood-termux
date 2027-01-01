[![Blood](https://raw.githubusercontent.com/anomalyco/blood/dev/docs/assets/blood.svg)](https://blood-lang.org/)

# Blood for Termux

Native Android/Termux build of the [Blood](https://github.com/anomalyco/blood) compiler
(`android-arm64`, API 28+). The compiler is cross-built with the Android NDK against Bionic
and runs directly in Termux without proot, a glibc loader, or a compatibility shim.

## What this repo contains

- `VERSION` — upstream Blood release to build (`v0.0.30`).
- `termux.patch` — source-level changes applied to that exact upstream tag.
- `build.sh` — reproducible cross-build: clone upstream at the pinned commit, apply the patch,
  bootstrap from the official x86_64 release, build `android-arm64` with the NDK, verify the
  ELF interpreter/dependencies, and package `dist/blood-vX-android-arm64.tar.xz`.
- `.github/workflows/release.yml` — runs `build.sh` on `ubuntu-24.04`, uploads the artifact,
  and creates a **draft** GitHub release for device smoke testing.
- `LICENSE` — MIT notice covering upstream Blood and TermuxVoid changes.

## Termux changes

The patch in `termux.patch` is written specifically for this build:

- Treat the Android/Termux host as `ANDROID_ARM64`; use Termux `clang` for on-device builds
  and disable upstream self-update/install on Android.
- Disable runtime libLLVM loading (Bionic lacks `dlinfo`) and the x86-64 JIT.
- Handle Android `/data` traversal via an `O_PATH` fallback, use `faccessat` without
  `AT_EACCESS`, and avoid `copy_file_range` (missing on Bionic API 28).
- Resolve `getloadavg` with `dlsym`.
- Use Termux-aware temp paths from the startup environment, `/system/bin/sh` for shell
  commands, and `$PREFIX/etc/tls/cert.pem` (via `Env.Snapshot`) with the upstream POSIX and
  Android system CA fallbacks.
- Seal the standard library store on-device instead of requiring a prebuilt Linux store.

## Install

Once a release is published, the TermuxVoid package installs the archive to
`$PREFIX/opt/blood`, seals the std-store beside the binary, and symlinks
`$PREFIX/bin/blood` to `$PREFIX/opt/blood/bin/blood` without changing any environment variables:

```bash
pkg install blood
blood --version
```

Requirements: Android 9+ (API 28+), arm64 Termux, and Termux `clang` 18+ (`pkg install clang`).
About 500 MB free storage is recommended for the compiler and sealed std-store.

### Manual use from an archive

```bash
tar -xJf blood-v0.0.30-android-arm64.tar.xz
(cd blood/share/std-src && ../../bin/blood build --std-store ../../bin/std-store)
./blood/bin/blood --version
```

The binary finds `std-store` beside itself and `clang` on `PATH`; `BLOOD_STD_STORE` and
`BLOOD_CC` remain optional overrides. The package recipe performs the seal step during install.

## Build from source

Needs a Linux x86_64 host (GitHub Actions uses `ubuntu-24.04`), `git`, `curl`, `file`,
`binutils`, `xz`, an Android NDK, and the pinned upstream x86_64 release (downloaded and
SHA-256 verified by `build.sh`).

```bash
export ANDROID_NDK_HOME=/path/to/android-ndk-r27c
bash build.sh
```

Outputs:

```text
dist/blood-v0.0.30-android-arm64.tar.xz
dist/SHA256SUMS.txt
```

The workflow triggers on pushes to `main` that touch `VERSION`, `termux.patch`, `build.sh`,
`LICENSE`, or the workflow itself, and can be run manually with `workflow_dispatch`. It creates
a draft release; publish it only after smoke-testing the artifact on a device.

## Limitations

- `android-arm64` only (upstream's Android target is arm64-only); no 32-bit or x86 Android build.
- Requires Termux `clang` for compiling Blood programs on-device.
- In-process libLLVM and x86-64 JIT are disabled; `BLOOD_CC` (Clang) is the compiler backend.
- `blood update` and automatic compiler self-install are disabled on Android; update through
  the TermuxVoid package manager.
- Blood is early pre-alpha upstream software; its cryptography and TLS are unaudited.

## Credits and license

- [anomalyco/blood](https://github.com/anomalyco/blood) — upstream compiler and standard
  library, MIT, Copyright (c) 2026 Anomaly.
- [TermuxVoid](https://github.com/termuxvoid) — Termux patches, build script, and packaging.

This repository and its patch are licensed under the MIT License; see [`LICENSE`](LICENSE).
Release archives also include upstream `LICENSE`, `THIRD-PARTY-NOTICES.md`, and
`UNICODE-LICENSE.txt`.

This is an unofficial community build and is not affiliated with or endorsed by the Blood
authors or the Termux project.
