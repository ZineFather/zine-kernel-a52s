# ZineROM A52s daily-use performance audit

The first daily-use tuning build changes the kernel's default CPUFreq governor from `performance` to `schedutil`. The target already includes WALT scheduling, utilization clamping, CPUFreq `schedutil`, Samsung input boost, Adreno devfreq/KGSL, zRAM, LRU generation, PSI, and several storage schedulers. No physical SM-A528B comparison has been run, so no responsiveness, frame-time, app-launch, thermal, or battery improvement is claimed.

This audit's build and test results describe the rootless `main`/`schedutil` variant. The separate `ksu-next-oneui7` branch selects `performance` by default and includes KernelSU Next; its profile and build checks are recorded in [KSU_NEXT_PERFORMANCE_PROFILE.md](KSU_NEXT_PERFORMANCE_PROFILE.md).

## Change in this build

The active `a52sxq_kor_single_defconfig` now selects `CONFIG_CPU_FREQ_DEFAULT_GOV_SCHEDUTIL=y` and unsets the `performance` default. The `performance` governor remains compiled and available. Qualcomm's EPSS hardware frequency tables, CPU voltage settings, and maximum operating points are untouched.

Linux defines `performance` as requesting the highest frequency allowed by the policy. `schedutil` derives requests from scheduler utilization and therefore gives the policy a workload-responsive default instead of continuously asking for its maximum. The scheduler, driver, firmware, and thermal limits still constrain the actual operating state.[1]

The One UI power service or another privileged boot-time service may replace this default after boot. Read each live `scaling_governor` policy on the phone before interpreting this change. The kernel source repository does not contain ZineROM's complete runtime power-service configuration.

## Audit by subsystem

| Area | Existing support found | Change in this build | Reason for retaining other settings |
|---|---|---|---|
| CPU scheduler and CPUFreq | WALT, uclamp, preemption, high-resolution timers, 250 Hz tick, and schedutil are enabled. | Default governor becomes schedutil. | No static frequency floor, forced boost, new EPSS point, or uclamp minimum is introduced. The handset's power HAL policy and device measurements are not present in this build environment. |
| Adreno GPU | KGSL and Qualcomm Adreno-TZ devfreq support are enabled. The Yupik device-tree power-level tables include GPU frequencies from 180 MHz through 812 MHz.[7] | No GPU table, voltage, governor, bus vote, or thermal-limit changes. | KGSL policy and GPU/bus thermal behavior are coupled. Raising floors or replacing the governor without traces could increase heat and worsen sustained frame consistency. |
| RAM and reclaim | PSI, LRU generation, multiple kswapd support, process reclaim, zRAM, zRAM writeback, memcg swap, and Android low-memory support are enabled. | No reclaim knob or zRAM size/compression change. | Kernel config only proves feature availability. Live zRAM size, algorithm, writeback, swap priority, LMKD thresholds, and memory-pressure workload are controlled at runtime. Android's kswapd and lmkd cooperate under pressure.[2][3] |
| Storage | EXT4/F2FS, MQ Deadline, Kyber, BFQ, and the SSG module are available. | No scheduler default, filesystem, mount option, discard, or writeback change. | The mounted partition layout and per-device active scheduler require handset inspection. Scheduler results vary with storage hardware and mixed I/O workloads. |
| Touch and UI | Samsung input booster is enabled in the target DTS. The touch entry requests a 200 ms head interval and 300 ms tail interval, with existing CPU/DDR/HMP/LPM resource values. | Existing input-boost values and display policy are retained. | Their resource encodings are vendor-specific; changing them without verified runtime semantics or touch/frame traces could raise idle power or conflict with the ROM. |
| Thermal and battery | TSENS, thermal zones, CPU/GPU cooling, Qualcomm DCVS thermal limits, and emergency thermal paths remain enabled. | No protection, trip point, cooling device, or battery policy is disabled or relaxed. | A sustainable profile cannot be selected from source inspection alone; it requires repeated warmed-device runs. |

The zRAM driver exposes live setup and statistics separately from compile-time support. Its active disk size, algorithm, writeback backing device, and swap state must be read from the running phone.[3] Storage filesystems and governors are also not being remounted or forced by this kernel change.

## Build and validation status

This source change is a compile-time default-policy change. A successful build and valid ZIP can confirm that the kernel and packaging pipeline accept it; they cannot confirm that the device boots, that One UI leaves `schedutil` selected, or that the change improves performance.

The prior local baseline build compiled Linux 5.4.289 with 21 warnings and no compiler errors. The corrected local tuning build completed as Linux `5.4.289-Zine-Kernel-v1`; its resolved `out/.config` selects `CONFIG_CPU_FREQ_DEFAULT_GOV_SCHEDUTIL=y` and leaves the performance default unset. The build log contains 17 warning diagnostics and no `error:` lines. The One UI 7 ZIP passed SHA-256 verification and `unzip -t`, contains `boot.img`, `dtbo.img`, and `vendor_boot.img`, and contains all 84 built kernel modules with an exact filename-set match. These are compile/package checks only, not evidence that the phone boots or performs better.

GitHub Actions run [50518788513](https://github.com/ZineFather/zine-kernel-a52s/actions/runs/50518788513), triggered by the corrected commit, failed before any job steps ran; it produced no build log or hosted artifacts. The earlier Actions attempts also failed before job steps. No physical SM-A528B boot, baseline comparison, benchmark, frame-time, app-launch, thermal, or battery test has been performed. The handset is required for those results and for verifying that One UI retains the schedutil default after boot.

The TWRP installer writes `boot`, `dtbo`, and `vendor_boot`. Back up matching originals from the exact ZineROM One UI 7 build first and keep a recovery route available. A ROM dirty-flash is not guaranteed to restore all three partitions; the reliable rollback is restoring the exact matching original images.

## Repeatable baseline-versus-tuned test

Use the same handset, ROM build, apps, display refresh rate, brightness, radio state, battery range, and ambient conditions for both kernels. Record each kernel's `uname -a`, build fingerprint, live governor per CPU policy, min/max limits, GPU governor/frequency limits, active I/O scheduler, zRAM configuration, thermal state, and battery status. The included `scripts/capture_a52s_state.sh` collects read-only state snapshots over ADB.

Run at least five repetitions of each short test after a reboot and a fixed warm-up. Alternate kernel order across separate sessions when possible. Report the median and P90/P95/P99 where the tool provides distributions. Keep the raw output and note failed or interrupted runs.

| Objective | Measurement procedure | Report |
|---|---|---|
| CPU | Run the same version of Geekbench CPU workload five times per kernel, in the same battery/thermal state. Capture all scores and clocks/thermal snapshots. | Per-run single/multi-core results, median, and any throttling. |
| GPU and sustained behavior | Run the same version and graphics settings of a repeatable 3D workload. Include a 20-minute sustained loop with periodic state captures. | Scores, frame-time distribution if exposed, temperatures, GPU frequency, and any thermal limit events. |
| RAM and app retention | Reopen a fixed list of the same 10–12 apps in the same order after using a fixed foreground workload. Record process reloads, swap/zRAM stats, memory PSI, and LMKD kills. | Number of app reloads, memory PSI, swap-in/out, zRAM compression/use, and killed processes. |
| Storage | Run the same version and dataset of one storage benchmark. Use identical free space and do not clear caches selectively between kernels. | Sequential and random read/write latency and throughput; report median over five runs. |
| App launch | Measure cold starts of the same apps with Android Macrobenchmark `StartupTimingMetric`, or consistently use `am force-stop` followed by `am start -W` and save each output. | TTID/TTFD or `ThisTime`/`TotalTime` per run, with median and spread. |
| UI frame pacing | Record the same scroll/animation journey with Macrobenchmark `FrameTimingMetric` or Perfetto FrameTimeline on Android 12+. Compare frame-duration percentiles and missed/present-late frames. | P50/P90/P95/P99 frame timing, deadline overruns, and jank classifications. |
| Thermal | Capture temperatures, governor limits, CPU/GPU frequencies, and thermal-service status before, during, and after sustained CPU/GPU loads. | Initial/peak temperatures, time to first limit, throttling intervals, and sustained score/frame-time decay. |
| Battery | For idle and a fixed mixed-use workload, run equal durations from matched charge/temperature conditions with display and radios held constant. Use external power measurement where available; otherwise save battery counters and Batterystats. | mAh or energy over time where measurable, percentage change as a coarse secondary measure, and sleep/idle residency. |

Android Macrobenchmark can report startup and frame timing metrics; Perfetto FrameTimeline distinguishes app, SurfaceFlinger, and display presentation jank. PowerMetric is hardware-limited and Android's Batterystats documentation now notes Battery Historian is no longer actively maintained.[4][5][6]

### Safe snapshot and rollback commands

Run the snapshot collector from a host with Android Platform Tools installed:

```bash
bash scripts/capture_a52s_state.sh original
bash scripts/capture_a52s_state.sh zine-schedutil
```

Save benchmark outputs in separate `results/original/` and `results/zine-schedutil/` directories. Do not run destructive memory-pressure tests on a device with unsaved data. Do not clear caches or change thermal settings between kernel comparisons.

For recovery, restore the exact original `boot.img`, `dtbo.img`, and `vendor_boot.img` from the tested ROM build. This audit does not claim a boot test or any measured performance gain.

## Separate peak/KSU Next branch

The `ksu-next-oneui7` branch leaves `main` unchanged. Its resolved configuration selects `CONFIG_CPU_FREQ_DEFAULT_GOV_PERFORMANCE=y`, built-in `CONFIG_KSU=y`, and `CONFIG_KSU_SYSCALL_TABLE_HOOK=y`. It leaves the schedutil default and KSU kprobes hook disabled. KernelSU Next is pinned to `v3.4.0-legacy`. The performance governor requests the highest frequency allowed by the active policy; the branch adds no operating point, overclock, voltage/PLL change, or thermal bypass.[1] [8] [9]

The first full compile found that the upstream KSU ARM64 memory-patching code compiled a P4D-leaf branch unsupported by this three-level page-table configuration. A small versioned compatibility patch is applied by the builder. The failing KSU object then compiled, and the full kernel and package build completed as `5.4.289-Zine-Kernel-v1`.

The resulting TWRP ZIP is `Zine_2026-12-19_One-UI_KernelSU_Next-v3.4.0-legacy_a52sxq.zip`. SHA-256 verification and `unzip -t` passed. It contains `boot.img`, `dtbo.img`, and `vendor_boot.img`. The built and packaged module filename sets match exactly at 84 modules. The output log reports KernelSU Manager signature size `0x3e6` and hash `79e590113c4c4c0c222978e413a5faa801666957b1212a328e46c00c69821bf7`.[10]

GitHub Actions run [50554104454](https://github.com/ZineFather/zine-kernel-a52s/actions/runs/50554104454) also failed before any job steps ran; the job details show zero steps and no runner name, and no job log was available. Earlier run [50528421385](https://github.com/ZineFather/zine-kernel-a52s/actions/runs/50528421385) likewise failed before its steps. Thus CI did not compile or package this branch; the successful compile and ZIP checks above were performed locally. No physical-device boot, Manager signature recognition, root grant, animation benchmark, or thermal/performance measurement has been performed. The ZIP's input boot images are not confirmed to match the exact ROM build currently installed on the user's phone.

## References

[1]: https://www.kernel.org/doc/html/v4.14/admin-guide/pm/cpufreq.html "CPU Performance Scaling"
[2]: https://developer.android.com/topic/performance/memory/guide/kswapd-lmkd-interaction "kswapd and lmkd interaction"
[3]: https://docs.kernel.org/admin-guide/blockdev/zram.html "zram compressed RAM-based block devices"
[4]: https://developer.android.com/topic/performance/benchmarking/macrobenchmark-metrics "Capture Macrobenchmark metrics"
[5]: https://perfetto.dev/docs/data-sources/frametimeline "Android jank detection with FrameTimeline"
[6]: https://developer.android.com/topic/performance/power/setup-battery-historian "Profile battery usage with Batterystats and Battery Historian"
[7]: https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g/blob/44226ac1ba29facb2a2056de53be9144b5bf0647/arch/arm64/boot/dts/vendor/qcom/yupik-gpu.dtsi "Yupik GPU device-tree power levels"
[8]: https://kernelsu-next.github.io/webpage/pages/how-to-integrate-for-non-gki.html "KernelSU Next non-GKI integration guide"
[9]: https://github.com/KernelSU-Next/KernelSU-Next/blob/v3.4.0-legacy/kernel/Kconfig "KernelSU Next legacy hook options"
[10]: https://raw.githubusercontent.com/KernelSU-Next/KernelSU-Next/8af3d4fec33be32fa5d3f8dae4f380fac45bf2cd/kernel/Kbuild "Pinned KernelSU Next Kbuild defaults"
