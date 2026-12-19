# Snapdragon 778G frequency feasibility on Galaxy A52s

**4 GHz is not a supported CPU operating point for the Galaxy A52s Snapdragon 778G platform.** Qualcomm specifies the Kryo 670 CPU at up to 2.4 GHz [1]. The kernel's A52s CPUFreq path reads its available frequency and voltage points from Qualcomm EPSS hardware lookup tables. Adding a 4,000,000 kHz label to a software table would not create a corresponding silicon, PLL, voltage, or firmware operating point [3] [4].

The defensible maximum performance configuration is the existing hardware-supported CPUFreq table, with the `performance` governor requesting the top available point. Qualcomm's public platform ceiling is 2.4 GHz. The exact Samsung A52s per-policy table must be read from the target device at runtime because the numeric CPU points are not hard-coded in the Linux device tree [1] [4] [5].

## CPU architecture and clock control

Qualcomm specifies a 64-bit Kryo 670 CPU with a platform maximum of 2.4 GHz [1]. The A52s device tree contains eight logical CPU nodes, grouped by the Yupik EPSS controller into three frequency domains [4].

The Samsung A52s Korean DTBO Makefile layers its `a52sxq_kor_single` board overlays on `yupik.dtb` [3]. The Yupik tree binds the CPU policies to `qcom,cpufreq-hw-epss` and maps CPUs 0–3, 4–6, and 7 to separate domains. It does not declare a static numeric CPU OPP list [4].

The Qualcomm CPUFreq driver reads each domain's frequency and voltage LUT registers. It derives the Linux CPUFreq table and operating points from those register values during driver initialization [5]. The target kernel therefore cannot create a valid 4 GHz operating point by changing only the governor, a userspace manager, an OPP list, or a displayed frequency string. The Linux source and public product specification contain no validated 4 GHz CPU PLL/voltage operating point for this device [1] [4] [5].

The Yupik CPU map groups the eight logical CPUs into three EPSS policies [4]:

| EPSS policy | CPUs in the device tree |
| --- | --- |
| 0 | 0–3 |
| 1 | 4–6 |
| 2 | 7 |

These mappings identify shared frequency-control domains; they do not disclose the numeric frequency bins.

### PLL control and the silicon ceiling

The Qualcomm driver selects a performance-state index in the EPSS domain and reads that index back to report the selected frequency. Its frequency and voltage values come from the hardware LUT [5]. This is a table-driven interface, not a Linux API for setting any arbitrary CPU PLL frequency.

The reviewed Yupik kernel source has no Yupik-specific CPU PLL rate driver or published CPU PLL/VCO maximum in its Qualcomm clock-driver tree [8]. Qualcomm's public product material specifies an operating rating, not the silicon's absolute failure threshold. The exact physical limit above the rated operating range is therefore not established by these public sources.

The 3.5 GHz target is 45.8% above Qualcomm's 2.4 GHz rating. The 4.0 GHz target is 66.7% above it [1]. Neither target appears as a validated A52s operating point in the reviewed kernel or Qualcomm specification. The public A52s kernel release description mentions general CPU/RAM tweaks but gives no measured CPU-overclock frequency [9].

Qualcomm's product brief and current Snapdragon 778G specification list Kryo 670 at up to 2.4 GHz [1] [2]. This is the published platform maximum. It does not say that every A52s policy will expose or sustain 2.4 GHz under all temperatures, power limits, firmware settings, or workloads.

## Supported kernel configuration

No CPU frequency table, voltage table, PLL setting, or thermal threshold has been raised. The existing A52s defconfig already enables the Qualcomm hardware CPUFreq driver and selects `performance` as the default governor [6]. That governor requests the highest frequency available to the policy. Qualcomm DCVS/thermal limits, firmware restrictions, and cooling devices can still lower the operating point.

Thermal safeguards remain enabled. The configuration enables the Linux thermal framework, CPU thermal cooling, TSENS, Qualcomm thermal support, CPU isolation and hotplug cooling, and voltage cooling [6]. The Yupik thermal device tree connects CPU-specific thermal zones to CPU isolation and hotplug cooling devices, and maps temperature trips to the prime CPU-cluster cooling device [7]. This project does not disable or relax those controls.

A root-capable kernel manager may choose among frequencies exposed by the active CPUFreq policy. It cannot add an unsupported hardware state. CPU-Z is a monitor, not a frequency controller, and a displayed frequency alone does not prove the CPU sustained that clock.

## Evidence status

| Evidence layer | Finding | Status |
| --- | --- | --- |
| Advertised | Qualcomm lists Kryo 670 at up to 2.4 GHz. | Official platform specification [1] [2] |
| Experimentally validated maximum | No project test has been run on an SM-A528B, and the reviewed A52s kernel release description reports no measured CPU-overclock clock. | No device-level result established [9] |
| Kernel-configured | A52s DTBO targets Yupik; CPUFreq reads the EPSS hardware LUT. Default governor is `performance`; thermal and cooling features remain enabled. | Verified in source and defconfig [3] [4] [5] [6] [7] |
| Built | Local ARM64 build completed as `5.4.289-Zine-Kernel-v1`; the flashable ZIP contains rebuilt `boot`, `dtbo`, and `vendor_boot`. | 21 warnings, no errors; ZIP integrity and SHA-256 validated |
| Physically verified | No boot, frequency, thermal, stability, or sustained-load test has been run on a physical SM-A528B with the exact ZineROM One UI 7 build. | Not verified |

The numerical EPSS LUT contents and highest Linux-reported A52s CPUFreq value have not been captured from the handset. The supported software ceiling is the top point exposed by that device's runtime hardware table, subject to thermal and firmware limits. The public Qualcomm maximum is 2.4 GHz; no source evidence supports a 4 GHz point.

## Build and package

The GitHub Actions workflow in `.github/workflows/kernel-build.yml` compiles the ARM64 kernel, DTBO, Yupik base DTB, configuration, and build log. It does not produce a flashable ZIP because the ROM-specific `boot.img` and `vendor_boot.img` are intentionally excluded from Git.

A fresh local build completed with kernel release `5.4.289-Zine-Kernel-v1`. The [build log](build_2026-12-18.log) records 21 warnings and no errors. The [rebuilt local ZIP](Zine_2026-12-17_One-UI_a52sxq_rebuilt.zip) passed `unzip -t`; its [per-file checksum sidecar](Zine_2026-12-17_One-UI_a52sxq_rebuilt.zip.sha256) validates SHA-256 `588dfeee1ce44053ad8a5d3d87f07bd645936e21cec5a7c9b0d0eaaaf798996d`. Its input `boot.img` and `vendor_boot.img` byte-match the assets in the read-only ZineROM `fifteen` branch at the inspected commit [10]. The boot repacker prints the inherited header value `OS_VERSION 11.0.0`; the build leaves that source metadata unchanged. The repository's `SHA256SUMS.txt` remains unchanged because it verifies the older published prerelease asset.

To reproduce the local TWRP ZIP, use those exact `boot.img` and `vendor_boot.img` inputs. Put them in `local-rom-images/zinerom-oneui7/`, then run:

```bash
BUILD_JOBS=4 ./build_kernel_zip.sh 2>&1 | tee build.log
ZIP="Zine_YYYY-MM-DD_One-UI_a52sxq.zip"  # use the ZIP name printed by the script
sha256sum -c "$ZIP.sha256"
unzip -t "$ZIP"
```

The builder writes `boot`, `dtbo`, and `vendor_boot`. A ZIP built from matching ROM inputs is still experimental until booted and tested on the physical SM-A528B. Back up those three partitions and verify recovery access before flashing. If the kernel bootloops, restore the matching original partition images; dirty-flashing the ROM without formatting `/data` is not guaranteed to rewrite all three partitions.

## On-device verification

First boot the kernel and confirm its release string:

```sh
adb shell uname -a
adb shell cat /proc/version
```

Read the available operating points and policy caps. Values in CPUFreq sysfs are normally expressed in kHz:

```sh
adb shell su -c '
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  echo "=== $p ==="
  for f in related_cpus scaling_governor scaling_available_frequencies \
           cpuinfo_min_freq cpuinfo_max_freq scaling_min_freq scaling_max_freq; do
    [ -r "$p/$f" ] && printf "%s: " "$f" && cat "$p/$f"
  done
done'
```

The highest value in `scaling_available_frequencies` is the top frequency the kernel policy exposes at that time. Check that no policy lists `4000000`; do not accept an app label as evidence. The Samsung/Qualcomm firmware table is the source of the actual available points.

During a short, controlled workload, record the current-frequency interface where the device exposes it, the thermal-zone readings, and kernel messages. For example:

```sh
adb shell su -c 'for p in /sys/devices/system/cpu/cpufreq/policy*; do echo "$p"; cat "$p/scaling_cur_freq" 2>/dev/null; cat "$p/cpuinfo_cur_freq" 2>/dev/null; done'
adb shell su -c 'for z in /sys/class/thermal/thermal_zone*; do printf "%s " "$z"; cat "$z/type" "$z/temp" 2>/dev/null | tr "\n" " "; echo; done'
adb shell su -c 'dmesg | grep -Ei "cpufreq|epss|dcvsh|thermal|tsens"'
```

A52s `cpuinfo_cur_freq` is mapped from the EPSS performance-state register to the frequency LUT by the Qualcomm driver [5]. It confirms the selected hardware state, but it is not an independent PLL-frequency instrument.

For a separate clock-rate cross-check, use the ARM PMU `cpu-cycles` event if the kernel exposes it. Pin a CPU-bound test to one core and measure both cycles and task-clock over the same run. The ratio of counted CPU cycles to task-clock seconds estimates the average active core clock during that test:

```sh
adb shell su -c 'perf stat -e cpu-cycles,task-clock -- taskset -c 7 /data/local/tmp/cpu-bound-test'
```

The `perf` binary, PMU event, and `taskset` may not be available in every Android build. Keep the test short, retain thermal protections, and save the raw counter output with the sysfs and thermal logs. Report the highest LUT point, EPSS state readback, PMU-derived average, peak sample, and sustained result as separate measurements.

## References

[1]: https://www.qualcomm.com/content/dam/qcomm-martech/dm-assets/documents/Snapdragon-778G-5G-Product-Brief.pdf "Qualcomm Snapdragon 778G 5G Product Brief"
[2]: https://www.qualcomm.com/products/mobile/snapdragon/smartphones/snapdragon-7-series-mobile-platforms/snapdragon-778g-5g-mobile-platform "Qualcomm Snapdragon 778G 5G Mobile Platform specifications"
[3]: https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g/blob/44226ac1ba29facb2a2056de53be9144b5bf0647/arch/arm64/boot/dts/samsung/a52/a52sxq/Makefile "A52sxq DTBO build definition at the inspected upstream commit"
[4]: https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g/blob/44226ac1ba29facb2a2056de53be9144b5bf0647/arch/arm64/boot/dts/vendor/qcom/yupik.dtsi "Yupik CPU domains and EPSS controller at the inspected upstream commit"
[5]: https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g/blob/44226ac1ba29facb2a2056de53be9144b5bf0647/drivers/cpufreq/qcom-cpufreq-hw.c "Qualcomm CPUFreq hardware LUT driver at the inspected upstream commit"
[6]: https://github.com/ZineFather/zine-kernel-a52s/blob/main/arch/arm64/configs/vendor/a52sxq_kor_single_defconfig "Zine A52sxq defconfig"
[7]: https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g/blob/44226ac1ba29facb2a2056de53be9144b5bf0647/arch/arm64/boot/dts/vendor/qcom/yupik-thermal.dtsi "Yupik CPU thermal cooling configuration at the inspected upstream commit"
[8]: https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g/tree/44226ac1ba29facb2a2056de53be9144b5bf0647/drivers/clk/qcom "Qualcomm clock drivers in the inspected kernel source tree"
[9]: https://xdaforums.com/t/kernel-a528b-n-bone-machines-custom-android-kernel-with-kernelsu-next-v3-2-0-legacy-for-a52s-5g.4790917/ "A52s custom-kernel release thread"
[10]: https://github.com/ZineFather/legacy_zine_a52s_private/tree/3da1b757e6b13b40cb396715ee085f3cf6f8c674/prebuilts/kernels/a52sxq "ZineROM fifteen branch A52sxq boot-image assets"
