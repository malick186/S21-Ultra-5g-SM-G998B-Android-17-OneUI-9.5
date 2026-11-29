# Stability 1.3 RC1 changelog

Stability 1.3 RC1 targets the unlocked Exynos Galaxy S21 Ultra 5G **SM-G998B** (`p3s`) on Samsung firmware **G998BXXSJHZC2**, bootloader revision 19. It combines the key-free Stability 1.2 clean installer with the exact Stability 1.3 Wi-Fi and PCIe vendor-boot image tested on the reference handset. The port uses the Android 17 Galaxy S26 donor with One UI reporting `90500`. The donor archive was `S942BXXU5BZJA` and the running framework identifies itself as `S942BXXU5CZJJ`. [Flashing and verification instructions](FLASHING-STABILITY-1.3.md) · [Build provenance and credits](../README.md#source-and-credits)

## Changes in this candidate

- **Wi-Fi and PCIe kernel modules.** Replace `dhd_bcm4389.ko` and `pcie-exynos-host-v0.ko` with the in-tree builds from the pinned Floppy Exynos 2100 source and original Clang, configuration and module ABI. BCM4389 routine power-management messages stay in the driver diagnostic buffer with reduced kernel-ring output. Expected PCIe L1SS and power-transition messages use debug level. Error paths and register readbacks remain in place. The qualified module build matched all 13,963 symbol records and both drivers' imported CRCs. [Kernel source, build and tests](STABILITY-1.3-KERNEL.md)
- **Matched boot components.** Keep the Stability 1.2 boot kernel, DTBO and verification partitions alongside the updated vendor boot. The updated image retained the other 282 modules, module load order, DTB and vendor-ramdisk records at assembly. [Image and module checksums](stability13-kernel-inputs.json)
- **Key-free first boot.** Remove the development PC's ADB allowlist and startup service from ODM. The runtime display profile lets Android manage USB debugging and host authorization normally. Users enable debugging and approve their own computer if needed. [Key-free assembly and checks](SHARING-STABILITY-1.2.md)
- **Recovery paths.** The combined installer accepts compatible p3s builds recognized by the TWRP version property or the explicit OrangeFox boot property. The clean path requires fresh, writable Data and Metadata before partition writes pass preflight. Runtime files are staged from ODM after Android creates the encrypted data directories. Format Data erases apps, accounts, settings and internal storage. [Clean-storage preflight](../packaging/stage-stability-runtime.sh)

## Fixes carried forward from Stability 1.2

| Area | Included fix |
| --- | --- |
| Boot, encryption and first unlock | Samsung vendor-boot layout and matched verification images. Earlier kernel init and vendor-driver startup fixes carry forward, alongside the PIN-to-credential-encrypted-storage handoff and the restored S21 VaultKeeper libraries used during startup. |
| Display and touch | The framework uses the active panel mode for display dimensions. HD+ uses 720 × 1600 at 320 dpi, FHD+ uses 1080 × 2400 at 480 dpi, and QHD+ uses 1440 × 3200 at 640 dpi. All three choices are available in Settings. The proportional densities keep visible interface size comparable across modes. |
| Camera and graphics | Use the matched Mali r38p0 stack and the stock SM-G998B MPI and MultiFrameProcessing30 wrappers for Night mode. The earlier clean-install Night capture completed 12 frames, denoised the result and saved a 4000 × 3000 JPEG that opened. |
| Android API compatibility | Retain Android 17 API 37.0 in the installed images. Earlier testing with the equivalent runtime correction let Maps cold-launch and search and Google Settings open without the missing-class exceptions seen under API 37.2. |
| Bluetooth media audio | Keep SBC software encoding by removing SBC from the Samsung hardware-offload capability list. The matching workaround restored audible A2DP media on a laptop receiver. |
| Root, app compatibility and UI | Keep the inherited KernelSU Next support and SELinux enforcing. Use the Stability 1.2 System UI and existing kernel scheduling policy. |

[Stability 1.2 clean-install results](STABILITY-1.2.md) · [Bluetooth workaround and rollback](BLUETOOTH-SBC-OFFLOAD.md) · [Project version history](../README.md#version-history)

## Device validation and release status

| Test | Evidence |
| --- | --- |
| Previous full clean install | The Stability 1.2 DEV LOCAL archive completed a clean install in Chiclet TWRP 3.7.1_12 v2. Setup reached One UI Home. All three resolutions fit the panel and responded to touch. Night mode completed its multi-frame capture and the saved JPEG opened. |
| Stability 1.3 vendor boot | The exact 64 MiB image was flashed via OrangeFox to the existing Stability 1.2 install. Both recovery and Android readbacks matched SHA-256 `556f453c44e8b9982a1765e22221efdcdb75af5a8a0725750d315d0e74a9ac37`. Android unlocked to Home and retained its encrypted data. |
| Wi-Fi and kernel logs | The update passed three warm reconnects and 30 gateway pings. Median reconnect time was 2.99 seconds. The targeted routine messages fell from 1,432 in the 1.2 sample to zero in the approximately 75-second 1.3 sample. The initial post-boot connection required one Wi-Fi off/on cycle. |
| Deep suspend and resume | A 90-second unplugged test recorded seven additional successful deep suspends, one failed attempt with `-16`, and zero resume failures. All five gateway pings succeeded after wake. |
| Combined RC1 ZIP in TWRP | The exact key-free ZIP passed signature verification, a clean install, and partition readback in TWRP 3.7.1_12-Chiclet_v2. First boot reached Welcome with Start visible and both display edges fitting. |
| Combined RC1 ZIP in OrangeFox | OrangeFox R12.0 Test 11 for `p3s` passed the same checks with this ZIP after Metadata was mounted read-write. Android booted and was reachable over ADB after USB debugging authorization. |

The 29 November 2026 RC1 clean-install tests covered the installer and first boot on one reference handset. Both matched the same ZIP SHA-256 `28fc2eec0fd690c4956bfe146c55bf7e1fa350cad50b2ede9d493ad8e88159e0` and the nine written partitions plus recovery. Post-clean RC1 Wi-Fi, suspend and camera regression testing remains open. [Recovery validation](FLASHING-STABILITY-1.3.md#recovery-validation)

## Open issues and experiments

- Video playback can still stutter. The Stability 1.2 reference run completed 15 local clips at FHD+, 480 dpi and fixed 60 Hz on Vulkan, with brief frame-pacing hitches and intermittent Facebook stutter still observed. Experimental refresh-rate, audio, GPU and scheduling changes are outside RC1. [Playback investigation](VIDEO-PLAYBACK-VALIDATION.md)
- Notification-shade frame misses remain measurable. The grouped-notification and render scheduling experiments have no verified general improvement. The optional Mali r38p1 port remains separate. [Earlier runtime experiments](POST-R7-UPDATES.md)
- Galaxy AI Call Screening and Samsung Language Core remain unavailable. The tested S26 ENN runtime and its CPU-only path failed before initialization on the reference Exynos 2100 kernel. Single Take's missing stock selfie-correction library passed an isolated loader test. A full Single Take capture still needs validation.
- LTE registered on the reference handset in earlier testing. 5G, broad carrier coverage, payment certification, car media audio and Bluetooth call audio remain unverified. Repeated cold-boot Wi-Fi auto-join, sustained network throughput and standby battery draw also need additional testing.

GitHub carries the source, recipes and validation notes. The complete recovery ZIP uses separately obtained Samsung and Google firmware and apps, which have their own redistribution terms. Source credits and license notices are in the [project README](../README.md#source-and-credits).
