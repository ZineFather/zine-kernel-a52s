# Zine Kernel for Galaxy A52s 5G

**Target:** Samsung Galaxy A52s 5G (`a52sxq`, SM-A528 family) running the Android 15 / One UI 7 build from ZineROM's `fifteen` ROM branch.

**Status: experimental adaptation — not yet verified by booting on a physical A52s running that exact ROM build.** Upstream documents support for AOSP and One UI in general, but that does not prove compatibility with every One UI 7 port or ZineROM build. Do not treat a successful compile as a successful device test.

This repository is a separate derivative of [bone-machine's A52s kernel](https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g) (GPL-3.0). The `legacy_zine_a52s_private` ROM repository is not modified or included here. Its `fifteen` branch is used only as the stated ROM/device compatibility reference.

## What this fork changes

- Kernel release suffix is `-Zine-Kernel-v1`, so the kernel version is visibly branded in Android's kernel-version information.
- The TWRP build path is restricted to ZineROM One UI 7; it refuses to build on an unrelated branch.
- The flashable ZIP builder requires `boot.img` and `vendor_boot.img` supplied from the exact ZineROM One UI 7 build being tested. It does not fall back to upstream's bundled images from another ROM release.
- A missing upstream-compatible seccomp filter-counter field was added so the source's existing seccomp code compiles consistently.
- No CPU frequency bins, voltage tables, or PLL settings have been added. Qualcomm specifies the Snapdragon 778G Kryo 670 CPU at up to 2.4 GHz. The A52s Yupik CPUFreq driver reads operating points from EPSS hardware LUTs; a software label cannot create a new hardware frequency. See [FREQUENCY_FEASIBILITY.md](FREQUENCY_FEASIBILITY.md) for source evidence and verification steps.
- On `main`, the daily-use tuning iteration changes the default CPUFreq governor from `performance` to scheduler-driven `schedutil`. WALT, uclamp, the stock EPSS frequency table, GPU policy, touch boost, zRAM setup, I/O scheduler availability, and all thermal protections are otherwise unchanged. See [PERFORMANCE_AUDIT.md](PERFORMANCE_AUDIT.md) for the audit and device test protocol.
- A ROM power service may override the kernel's default governor after boot. No physical SM-A528B comparison has been run, so no measured responsiveness, frame-time, app-launch, thermal, or battery gain is claimed.

## Separate experimental peak/KSU Next variant

The `ksu-next-oneui7` branch is a separate experimental build: it selects the `performance` CPUFreq governor as the default and integrates KernelSU Next v3.4.0-legacy as a built-in non-GKI root solution. It does not replace the rootless `main`/`schedutil` build. `performance` requests the highest frequency allowed by the active CPUFreq policy; Android power services or thermal/hardware policy can still change or constrain it. This branch adds no CPU frequency bin, overclock, voltage/PLL change, or thermal-protection bypass. KernelSU itself is for root management and does not raise CPU performance. See [KSU_NEXT_PERFORMANCE_PROFILE.md](KSU_NEXT_PERFORMANCE_PROFILE.md) for integration details, build/verification status, and device test steps.

The package embeds the ROM boot images present in the local build inputs. Match those images to the exact ZineROM release installed on the handset before flashing; the repository's general One UI 7 label alone does not guarantee an exact match.

## Build a TWRP ZIP

Build on a Linux host with the packages below installed. On x86_64, the script downloads the pinned Clang toolchain into the ignored local `toolchain/` directory. On ARM64 hosts, install the system LLVM 19 packages shown below; the script links those tools locally. It does not install tools system-wide.

The first experimental prebuilt ZIP is published as the [v1.0.0-test1 prerelease](https://github.com/ZineFather/zine-kernel-a52s/releases/tag/v1.0.0-test1). Verify that released asset against the repository's `SHA256SUMS.txt`. Each locally built ZIP gets its own `<zip-name>.sha256` sidecar; use that sidecar to verify local builds rather than the prerelease manifest.

1. Obtain `boot.img` and `vendor_boot.img` from the exact ZineROM One UI 7 / Android 15 package you intend to test. Do not use boot images from stock, One UI 8, another device, or another ROM build.
2. Place those two files in `local-rom-images/zinerom-oneui7/`. This directory is intentionally ignored by Git and must not be committed.
3. Run:

   ```bash
   ./build_kernel_zip.sh
   ```

4. The resulting ZIP is written to the repository root. It contains new `boot.img`, kernel-built `dtbo.img`, and repacked `vendor_boot.img`. The builder also writes a checksum sidecar next to the ZIP.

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
