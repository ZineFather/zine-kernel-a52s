# External research source notes (verified)

## Qualcomm official platform specification

Source: https://www.qualcomm.com/content/dam/qcomm-martech/dm-assets/documents/Snapdragon-778G-5G-Product-Brief.pdf

Fetched 2026-12-18. The Qualcomm Snapdragon 778G 5G product brief identifies its CPU as Kryo 670 and states “Up to 2.4 GHz” in the CPU specifications. This is a published maximum operating point, not a direct measurement of every device/firmware instance.

Official product specification page: https://www.qualcomm.com/products/mobile/snapdragon/smartphones/snapdragon-7-series-mobile-platforms/snapdragon-778g-5g-mobile-platform

## User's One UI 7 ROM source, read-only

Repository: https://github.com/ZineFather/legacy_zine_a52s_private

Branch inspected: `fifteen`, commit `3da1b757e6b13b40cb396715ee085f3cf6f8c674` (observed 2026-12-18; same SHA as the prior setup check). Device assets live under `prebuilts/kernels/a52sxq/`. No writes were made to this repository.

## Kernel source

Upstream used for the private derivative: https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g

The read-only upstream README describes Snapdragon 778G / SM7325, Linux 5.4.289 and generic One UI support. The upstream README's bundled One UI base images are from another release, so they were not used for this derivative. The experimental ZIP uses branch `fifteen`'s `boot.img` and `vendor_boot.img`. Device boot compatibility has not been hardware-tested.

## Focused A52s source findings (verified 2026-12-18)

- `arch/arm64/boot/dts/samsung/a52/a52sxq/Makefile` sets the base DTB to `../../../vendor/qcom/yupik.dtb` and assigns the Korean SM-A52sxq overlays to that base. An earlier broad grep hit in `blair.dtsi` is unrelated to this device target and is not used as evidence.
- `arch/arm64/boot/dts/vendor/qcom/yupik.dtsi` declares three `qcom,cpufreq-hw-epss` CPU frequency domains. It does not encode static CPU OPP frequency numbers for these CPU domains.
- `drivers/cpufreq/qcom-cpufreq-hw.c` reads frequency and voltage LUT registers from EPSS, converts them into a CPUFreq table, and creates corresponding OPPs. The running handset's hardware table supplies its precise available CPU frequency list.
- `arch/arm64/boot/dts/vendor/qcom/yupik-thermal.dtsi` defines CPU isolation and hotplug cooling devices, CPU voltage cooling, and thermal-zone cooling maps for individual CPUs and the prime cluster.
- The local A52sxq defconfig selects `CONFIG_CPU_FREQ_DEFAULT_GOV_PERFORMANCE=y` and enables the Qualcomm hardware CPUFreq driver, Linux CPU thermal, TSENS, Qualcomm thermal/DCVS, CPU isolation, CPU voltage cooling, and CPU hotplug cooling.
- Qualcomm's official product brief and official Snapdragon 778G page both list Kryo 670 CPU up to 2.4 GHz. Neither publishes an A52s-specific runtime LUT dump.

## Local source areas reviewed

- `arch/arm64/boot/dts/samsung/a52/a52sxq/`
- `arch/arm64/boot/dts/vendor/qcom/yupik.dtsi`
- `arch/arm64/boot/dts/vendor/qcom/yupik-thermal.dtsi`
- `drivers/cpufreq/qcom-cpufreq-hw.c`
- `drivers/clk/qcom/`
- `arch/arm64/configs/vendor/a52sxq_kor_single_defconfig`

## Additional PLL and overclock-evidence findings (2026-12-18)

- The reviewed upstream commit is `44226ac1ba29facb2a2056de53be9144b5bf0647` in https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g.
- `drivers/cpufreq/qcom-cpufreq-hw.c` reads the EPSS frequency and voltage lookup-table registers and constructs CPUFreq entries/OPPs from that runtime data. The Yupik CPU domain declarations do not contain static numerical CPU OPPs.
- No Yupik-specific CPU PLL rate driver or CPU PLL/VCO rate ceiling was found under the reviewed `drivers/clk/qcom/` source. The exposed Linux control path is the EPSS performance-state table. That does not disclose the absolute silicon failure limit or authorize arbitrary PLL programming.
- The public A52s kernel release thread describes general CPU/RAM tweaks and GPU tuning, but gives no measured CPU-overclock frequency: https://xdaforums.com/t/kernel-a528b-n-bone-machines-custom-android-kernel-with-kernelsu-next-v3-2-0-legacy-for-a52s-5g.4790917/
- A general Snapdragon 778G overclock thread does not supply a device-tested clock result: https://www.reddit.com/r/overclocking/comments/18a9jaf/how_do_i_overclock_a_snapdragon_778g_5g_safely/
- No physical SM-A528B overclock test was conducted in this project. The available public/device-specific sources do not establish an experimentally validated CPU frequency above the 2.4 GHz Qualcomm platform rating. The exact runtime A52s EPSS list still requires an on-device capture.

The fetched Qualcomm product brief also lists the Kryo 670 CPU as 64-bit and up to 2.4 GHz. It does not give the A52s-specific runtime table or the exact handset EPSS policy rates.

## Packaged boot-image provenance check

The local inputs `local-rom-images/zinerom-oneui7/boot.img` and `vendor_boot.img` have Git blob IDs `10181a5f2734419bea3f20945f21140815beed1a` and `157fd31a45dfa9ae86ab999767aaeb9dd98cdac3`, respectively. A read-only GitHub API listing of `ZineFather/legacy_zine_a52s_private` branch `fifteen` returned the same blob IDs and sizes for `prebuilts/kernels/a52sxq/boot.img` and `vendor_boot.img`. The build repacks those inputs with the new kernel and DTBO. The boot-image repacker prints inherited header metadata `OS_VERSION 11.0.0`; this field was not altered by the build and is not a physical compatibility test.
