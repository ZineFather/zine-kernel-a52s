# Zine Kernel for Galaxy A52s 5G

**Target:** Samsung Galaxy A52s 5G (`a52sxq`, SM-A528 family) running the Android 15 / One UI 7 build from ZineROM's `fifteen` ROM branch.

**Status: experimental adaptation — not yet verified by booting on a physical A52s running that exact ROM build.** Upstream documents support for AOSP and One UI in general, but that does not prove compatibility with every One UI 7 port or ZineROM build. Do not treat a successful compile as a successful device test.

This repository is a separate derivative of [bone-machine's A52s kernel](https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g) (GPL-3.0). The `legacy_zine_a52s_private` ROM repository is not modified or included here. Its `fifteen` branch is used only as the stated ROM/device compatibility reference.

## What this fork changes

- Kernel release suffix is `-Zine-Kernel-v1`, so the kernel version is visibly branded in Android's kernel-version information.
- The TWRP build path is restricted to ZineROM One UI 7; it refuses to build on an unrelated branch.
- The flashable ZIP builder requires `boot.img` and `vendor_boot.img` supplied from the exact ZineROM One UI 7 build being tested. It does not fall back to upstream's bundled images from another ROM release.
- A missing upstream-compatible seccomp filter-counter field was added so the source's existing seccomp code compiles consistently.
- No CPU frequency bins or voltage tables have been added beyond the SoC/kernel's supported tables. A 4 GHz overclock is not provided or promised; selecting frequencies through a root-capable manager can only select values the kernel actually exposes.

## Build a TWRP ZIP

Build on a Linux host with the packages below installed. On x86_64, the script downloads the pinned Clang toolchain into the ignored local `toolchain/` directory. On ARM64 hosts, install the system LLVM 19 packages shown below; the script links those tools locally. It does not install tools system-wide.

The first experimental prebuilt ZIP is published as the [v1.0.0-test1 prerelease](https://github.com/ZineFather/zine-kernel-a52s/releases/tag/v1.0.0-test1). Verify it against the repository's `SHA256SUMS.txt` before flashing.

1. Obtain `boot.img` and `vendor_boot.img` from the exact ZineROM One UI 7 / Android 15 package you intend to test. Do not use boot images from stock, One UI 8, another device, or another ROM build.
2. Place those two files in `local-rom-images/zinerom-oneui7/`. This directory is intentionally ignored by Git and must not be committed.
3. Run:

   ```bash
   ./build_kernel_zip.sh
   ```

4. The resulting ZIP is written to the repository root. It contains new `boot.img`, kernel-built `dtbo.img`, and repacked `vendor_boot.img`.

Debian/Ubuntu build dependencies:

```bash
sudo apt update && sudo apt install -y \
  curl git make binutils bc bison flex python3 \
  zip unzip cpio tar findutils sed grep coreutils kmod libssl-dev
```

For an ARM64 build host, also install:

```bash
sudo apt install -y clang-19 llvm-19 lld-19
```

## Flashing and recovery

The installer writes **all three** partitions: `boot`, `dtbo`, and `vendor_boot`. Before flashing, make a TWRP backup of those partitions (or copy the exact matching original images off-device), verify that recovery can access your backup, and confirm that you can return to TWRP/download mode. Keep the ROM package used to create the base images.

A kernel-only bootloop usually does not require formatting `/data`, but reflashing the ROM without a data wipe is **not guaranteed** to restore the kernel: that only works if the ROM installer rewrites the affected boot-related partitions. The reliable first recovery step is to restore the matching original `boot.img`, `dtbo.img`, and `vendor_boot.img` from the same ROM build. Follow the ROM maintainer's documented dirty-flash procedure if you need to reflash the ROM; do not assume its installer restores those images.

The ZIP has not been tested on-device. Treat first flashing as an experiment and have a working recovery path before proceeding.

## Frequency display and control apps

CPU-Z is a monitoring/diagnostic app; it does not set CPU frequencies. It is not bundled in this repository or installer because its APK is proprietary and redistribution is not authorized here. Install it separately from its official distribution if you want to inspect reported CPU information.

A separate root-capable kernel manager may adjust the standard CPUFreq controls exposed by the running kernel. It requires root, and it cannot create unsupported clock steps. CPU-Z readings can vary with load, thermal throttling, and sampling; they are not by themselves proof of sustained performance or stability.

## License and upstream credit

This kernel source is distributed under GPL-3.0 as inherited from upstream. Keep the upstream license and notices with any redistribution. Major upstream credit and original build details are documented in the source history and the upstream README.
