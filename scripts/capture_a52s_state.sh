#!/usr/bin/env bash
# Read-only Galaxy A52s state capture for baseline/tuned comparisons.
# Run from a host with Android Platform Tools installed; never changes device state.
set -u

LABEL="${1:-snapshot}"
STAMP="$(date +%Y%m%d_%H%M%S)"
OUT_DIR="${OUT_DIR:-results/${LABEL}}"
[[ "$LABEL" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "label may contain only letters, digits, dot, underscore, or hyphen" >&2; exit 2; }
mkdir -p "$OUT_DIR"
OUT_FILE="${OUT_DIR}/a52s_${LABEL}_${STAMP}.txt"

command -v adb >/dev/null 2>&1 || { echo "adb is required" >&2; exit 1; }
adb get-state >/dev/null 2>&1 || { echo "No authorized ADB device is connected" >&2; exit 1; }

{
  echo "label=$LABEL"
  echo "capture_time=$(date --iso-8601=seconds 2>/dev/null || date)"
  echo "host=$(uname -a)"
  echo

  section() { printf '\n===== %s =====\n' "$1"; shift; adb shell "$@" 2>&1 || true; }

  section "Device identity" sh -c 'getprop ro.product.model; getprop ro.product.device; getprop ro.build.fingerprint; getprop ro.build.version.release; getprop ro.build.version.security_patch'
  section "Kernel identity" sh -c 'uname -a; cat /proc/version; cat /proc/cmdline'
  section "CPUFreq policies" sh -c 'for p in /sys/devices/system/cpu/cpufreq/policy*; do [ -d "$p" ] || continue; echo "--- $p ---"; for f in related_cpus affected_cpus scaling_driver scaling_governor scaling_available_governors cpuinfo_cur_freq scaling_cur_freq cpuinfo_min_freq cpuinfo_max_freq scaling_min_freq scaling_max_freq stats/time_in_state; do [ -r "$p/$f" ] && { echo "[$f]"; cat "$p/$f"; }; done; done'
  section "CPU idle summary" sh -c 'for f in /sys/devices/system/cpu/cpu0/cpuidle/current_driver /sys/devices/system/cpu/cpu0/cpuidle/current_governor; do [ -r "$f" ] && { echo "[$f]"; cat "$f"; }; done'
  section "GPU and devfreq" sh -c 'for d in /sys/class/devfreq/*; do [ -d "$d" ] || continue; echo "--- $d ---"; for f in name governor available_governors available_frequencies cur_freq min_freq max_freq trans_stat; do [ -r "$d/$f" ] && { echo "[$f]"; cat "$d/$f"; }; done; done; for f in /sys/class/kgsl/kgsl-3d0/gpuclk /sys/class/kgsl/kgsl-3d0/max_gpuclk /sys/class/kgsl/kgsl-3d0/gpubusy; do [ -r "$f" ] && { echo "[$f]"; cat "$f"; }; done'
  section "Memory and pressure" sh -c 'cat /proc/meminfo; echo "--- /proc/swaps ---"; cat /proc/swaps; echo "--- pressure ---"; for f in /proc/pressure/cpu /proc/pressure/memory /proc/pressure/io; do [ -r "$f" ] && { echo "[$f]"; cat "$f"; }; done; echo "--- vm tunables ---"; for f in /proc/sys/vm/swappiness /proc/sys/vm/watermark_scale_factor /proc/sys/vm/dirty_ratio /proc/sys/vm/dirty_background_ratio; do [ -r "$f" ] && { echo "[$f]"; cat "$f"; }; done; echo "--- zram ---"; for z in /sys/block/zram*; do [ -d "$z" ] || continue; echo "[$z]"; for f in disksize comp_algorithm backing_dev mem_limit mm_stat io_stat bd_stat; do [ -r "$z/$f" ] && { echo "[$f]"; cat "$z/$f"; }; done; done'
  section "Block scheduler" sh -c 'for q in /sys/block/*/queue/scheduler; do [ -r "$q" ] && { echo "[$q]"; cat "$q"; }; done'
  section "Thermal zones" sh -c 'for z in /sys/class/thermal/thermal_zone*; do [ -d "$z" ] || continue; echo "--- $z ---"; for f in type temp policy; do [ -r "$z/$f" ] && { echo "[$f]"; cat "$z/$f"; }; done; done'
  section "Thermal service" dumpsys thermalservice
  section "Battery service" dumpsys battery
  section "Battery sysfs" sh -c 'for p in /sys/class/power_supply/*; do [ -d "$p" ] || continue; echo "--- $p ---"; for f in type status capacity voltage_now current_now temp charge_counter energy_now; do [ -r "$p/$f" ] && { echo "[$f]"; cat "$p/$f"; }; done; done'
  section "Display mode" dumpsys display
  section "LMKD properties" sh -c 'getprop | grep -i lmk || true'
  section "Memory summary" dumpsys meminfo
} | tee "$OUT_FILE"

printf '\nSaved snapshot: %s\n' "$OUT_FILE"
