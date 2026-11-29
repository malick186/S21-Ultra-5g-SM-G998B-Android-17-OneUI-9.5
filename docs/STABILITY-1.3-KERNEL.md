# Stability 1.3 Wi-Fi and PCIe kernel update

The in-tree vendor-boot update booted on one Exynos Galaxy S21 Ultra SM-G998B (`p3s`) on 29 November 2026 with firmware `G998BXXSJHZC2` and the Stability 1.2 ROM. The update replaced `dhd_bcm4389.ko` and `pcie-exynos-host-v0.ko` inside `vendor_boot`. The running ROM, boot kernel and verification partitions retained their baseline versions. Android unlocked to Home, the user data filesystem was preserved, and the active display mode was FHD+ at 480 dpi and 60 Hz. [Pinned inputs and tested checksums](stability13-kernel-inputs.json)

## Changes

- Keep normal BCM4389 runtime-PM idle, resume, trigger reset and busy messages in the driver's diagnostic buffer and suppress their kernel-ring output. Failure messages keep their original levels.
- Demote routine Exynos PCIe L1SS and power transition messages to debug level. Keep GPIO and MMIO readbacks unconditional at their original sites and preserve the failure branches.
- Build the two drivers as in-tree modules with the original Clang, kernel config and symbol ABI. Both loaded without the out-of-tree marker. Host verification matched all 13,963 symbol records, module identity and dependencies, and the 330 Wi-Fi and 105 PCIe imported CRCs.

The patch builds on the Floppy Exynos 2100 sources and credits the FlopKernel-Series, Samsung and Linux contributors. [Pinned Floppy source](https://github.com/FlopKernel-Series/flop_exynos2100_kernel/tree/113ce9d986f74e1526981324ec164e4d90930071) · [Wi-Fi and PCIe source patch](../patches/p3s-stability13-wifi-pcie-logging.patch) · [Project credits](../README.md#source-and-credits)

## Device validation

| Test | In-tree candidate |
| --- | --- |
| Wi-Fi reconnect | 3/3 manual off/on reconnects and 30/30 gateway pings. Median time to the first reply was 2.99 s, compared with 2.84 s on the warm external-module build and 2.97 s on the earlier Stability 1.2 baseline. The warm runs began about 448 s and 605 s after boot, respectively. |
| Kernel logging | Zero targeted Wi-Fi/PCIe routine messages in the 75.08 s run. The earlier Stability 1.2 test recorded 1,432 in 75.04 s. The external-module build also recorded zero targeted messages. Selected driver warning patterns were absent in these runs. |
| Deep suspend and resume | The 90-second unplugged, screen-off test recorded seven additional successful deep suspends, one failed suspend attempt (`-16`), and zero resume failures. All five gateway pings returned after wake. |
| Boot and data | Recovery and Android readback matched the signed candidate. The baseline boot, DTBO and both vbmeta hashes matched after flash. The other 282 vendor-boot modules, module load order, DTB, and other ramdisk records matched at assembly. |

Wi-Fi was enabled but disconnected at the first post-boot check. One off/on cycle restored the saved connection. Repeated cold-boot auto-join, sustained throughput and standby power draw remain open. Three timed runs show reconnect behavior on the reference setup and leave broader network coverage open.

The kernel trace found Samsung EMS/ECS initiating CPU7 hotplug. In the original shade run, none of the 25 late frames out of 385 was within 100 ms of a CPU7 transition. In a targeted run the three nearby late frames began 66–84 ms after CPU7 reactivated and had less than 1 ms of runnable wait each. The update carries the existing scheduler policy.

## Build the two modules

Use a pinned Floppy checkout and the matching Stability 1.2 kernel build output. The baseline output must have the resolved `.config`, `Module.symvers`, release header and original modules. Use the pinned Linux x86 Clang r596125 toolchain, Kbuild host dependencies, and `kmod` tools. The repository's [base build notes](BUILD.md) describe the source and host-tool setup. The matching [resolved configuration](../kernel.config) uses LF line endings for checksum comparison.

From this repository, apply only the two source patches to the pinned kernel checkout. Supply your own paths and a separate Linux build directory.

```sh
repo="$PWD"
git -C "$kernel_source" apply --index "$repo/patches/kernel.patch"
git -C "$kernel_source" apply --index "$repo/patches/p3s-stability13-wifi-pcie-logging.patch"
bash recipes/build-stability13-kernel-modules.sh \
  "$kernel_source" "$stability12_out" "$stability13_out" "$clang_root" "$module_output"
```

The recipe compiles only the two requested in-tree targets. It reads the pinned symbol CRCs of the other providers, regenerates the exports of the two updated modules, and verifies the full symbol table and both modules before publishing the local outputs.

A fresh build output on the existing Linux build host passed the ABI and in-tree metadata checks. Its module hashes differ from the device-tested binaries. The manifest identifies the actual installed test artifacts, and a rebuilt pair needs its own image and device verification.

For local vendor-boot assembly, start with the hash-pinned Stability 1.2 `vendor_boot`. Replace those two entries in its vendor ramdisk, preserving the other entries, load order, DTB and header parameters. Use the matching AVB signing profile and verify the resulting 64 MiB image and exact record changes. Keep a verified backup of the current partition and the compatible recovery on the test device before any device trial.

These sources and aggregate results document a tested vendor-boot component update. The device-tested image, compiled modules, signing inputs and raw handset captures stay local. Stability 1.2 remains the separately tested full clean installer. A clean-host full ROM or kernel build from the repository alone remains outside this validation.
