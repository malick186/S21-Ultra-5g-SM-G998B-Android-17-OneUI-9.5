# Stability 1.3 BZL3 Candidate

**Status: local candidate, not a Stable release.** This note documents the
locally held BZL3 Candidate ZIP and its current evidence. The full ZIP and
Samsung/Google firmware binaries are not hosted in this repository.

## Scope and provenance

The candidate uses the Stability 1.3 RC2 package as its base and selectively
adopts two libraries from the SM-S942B / INS donor build
S942BXXS7BZL3:

| Partition path | SHA-256 |
|---|---|
| system/lib64/libpng.so | d3bba0b38f0f0a70736a2f2dc5b040eef0c38a0ec124afe1cd75d52ff2868f74 |
| system/lib64/libvorbisidec.so | 84aa92d6c6e3cbfac7733ec333f7c405f6abbaa1d7cbc098abb516a0def7c01e |

This is not a full S942B BZL3 system port, a new S21 bootloader/modem package,
or a security-patch update. The installed build identity remains
S942BXXU5CZJJ with Android 17 / API 37.0 and the 2026-10-05 security patch
level. The target remains the Exynos Galaxy S21 Ultra SM-G998B (p3s) on
G998BXXSJHZC2, bootloader revision 19.

The signed local artifact is
MonsterROM-p3s-SM-G998B-Stability-1.3-BZL3-Candidate-LOCAL.zip.
Its SHA-256 is
928a8e199f53b1dd919a359546cac2bd16d773df64c3e1dc4b8fabfde30b300e
and its size is 8,688,749,929 bytes. The host-side CMS signature, ZIP entry
hashes and four partition payloads were verified. The ZIP is a clean installer:
Format Data erases apps, accounts, settings and internal storage.

The candidate retains the RC2 boot and verification images, the Stability 1.3
Wi-Fi and PCIe modules in vendor_boot, the proportional HD+/FHD+/QHD+ display
profiles, API 37.0 correction, SBC software-encoding default, and the matched
Mali r38p0 stack. It also retains the optional HyPer/TABoost archive without
activating it. The boot image is KernelSU-capable; Magisk is not included.
ADB debugging remains under Android's normal user-controlled settings and no
tester-specific ADB key is included.

The donor archive SHA-256 is
7b35c2554c300cdf6e1a244e0b15a86388cb7d1b4e227ab58e41420a8653380b.
The local ZIP and donor firmware remain outside GitHub. The repo publishes
source, notes and hashes only.

## Validation status

| Area | Current evidence |
|---|---|
| Host package validation | CMS signature, ZIP entry hashes and partition image hashes passed. |
| First boot | The owner reported that a clean install reached One UI Home. The BZL3 receipt still says the full clean-install test is pending, so the exact ZIP hash, recovery version and partition readback have not yet been tied together in a device test record. |
| Video playback | In the reported 15-clip run, clips 1–13 visibly stuttered while audio continued; clips 14–15 played smoothly. No BZL3 video fix is included or claimed. |
| Display profiles | The package receipt records physical edge fit and touch alignment for QHD+ / 640 dpi, FHD+ / 480 dpi and HD+ / 320 dpi. The associated receipt does not identify a BZL3-specific post-flash run by ZIP hash. |
| Night camera | The package receipt records 16/16 frames, successful completion and an openable JPEG. Treat this as carried validation until the exact BZL3 artifact is regression-tested. |
| Wi-Fi and suspend | The Wi-Fi/PCIe modules carry forward from Stability 1.3. The earlier reference tests are documented in STABILITY-1.3-KERNEL.md; cold-boot auto-join and longer standby behavior remain open. |
| Call features | Samsung Language Core / Call Screening and live incoming Text Call remain unverified on Exynos 2100. SIM calling/audio needs a BZL3 regression pass. 5G coverage is not claimed as a ROM fix. |
| Bluetooth | SBC software A2DP playback passed with a laptop receiver. Car/head-unit audio and Bluetooth call audio were not tested on this candidate. |

## Release blockers and next checks

1. Reconcile the embedded STABILITY_BUILD.json receipt with the exact artifact
   tested on the phone. Record the archive SHA-256, recovery name/version,
   format/install result, partition readbacks, first-boot result and test date.
2. Repeat the same 15 local clips on the BZL3 candidate and RC2 baseline with
   matched player, codec, display mode and refresh rate. Keep the video issue
   open until the physical screen and frame-presentation evidence agree over
   repeated runs.
3. Run the post-clean-install checks for incoming/outgoing SIM calls with
   two-way audio, Wi-Fi cold-boot reconnect, suspend/resume, Camera Night and
   Single Take, and all three display profiles.
4. Verify the exact BZL3 ZIP in each claimed recovery build before documenting
   TWRP or OrangeFox support. RC1 recovery results alone do not prove BZL3 ZIP
   compatibility.
5. Review the privacy-scan note before any public binary distribution. Known
   tester-marker variants did not match, but one generic build-host-like
   pattern was flagged in the inherited Samsung SecSettings.apk and remains
   for manual review. The full archive also contains proprietary firmware and
   applications; this repository therefore keeps the binary local.

Do not label this candidate Stable while the video issue and artifact-specific
validation record remain open. Other device variants are unsupported; the
installer must continue to reject models other than SM-G998B.
