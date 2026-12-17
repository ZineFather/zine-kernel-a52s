# ZineROM One UI 7 compatibility target

This kernel fork is intended for the Galaxy A52s 5G (`a52sxq`, SM-A528 family) running the Android 15 / One UI 7 ZineROM build represented by the `fifteen` branch of `ZineFather/legacy_zine_a52s_private`.

Read-only reference checked during setup:

- ROM branch: `fifteen`
- ROM branch commit at inspection: `3da1b757e6b13b40cb396715ee085f3cf6f8c674`
- Device boot-image inputs present there: `prebuilts/kernels/a52sxq/boot.img`, `prebuilts/kernels/a52sxq/vendor_boot.img`, and `prebuilts/kernels/a52sxq/dtbo.img`
- Kernel base: `bone-machine/android_kernel_samsung_sm7325_a52s_5g`, upstream `main` commit `44226ac1ba29facb2a2056de53be9144b5bf0647`

The ROM repository is only a compatibility reference; this fork does not modify it and does not mirror its ROM images. The build script requires the tester to supply boot and vendor-boot images from the exact ROM package being tested. It does not use the upstream repository's bundled base images, which are from a different ROM release.

Upstream's general One UI support statement is not proof that this exact ROM build will boot. Device boot testing, feature checks, and recovery validation remain outstanding until performed on the actual device.