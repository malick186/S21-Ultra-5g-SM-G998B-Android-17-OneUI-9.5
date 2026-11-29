# Flashing Stability 1.3 RC1 on the Galaxy S21 Ultra

Stability 1.3 RC1 is a **clean-install candidate** for the Exynos Galaxy S21 Ultra **SM-G998B** (`p3s`). It requires stock firmware **G998BXXSJHZC2**, bootloader revision **19**, an unlocked bootloader, and a compatible custom recovery. Build and test on a spare device if possible. A clean install erases apps, accounts, settings, and internal storage.

## Recovery validation

The exact key-free Stability 1.3 RC1 ZIP passed a clean installation in both recoveries on one reference SM-G998B on 29 November 2026. Both recoveries accepted the ZIP signature. All nine written partitions matched the release, and readback also confirmed the active recovery image.

| Recovery | Clean-install and first-boot result |
| --- | --- |
| TWRP 3.7.1_12-Chiclet_v2 | Format Data also refreshed Metadata. Android reached Welcome, with Start visible and both edges fitting the display. |
| OrangeFox R12.0 Test 11 for `p3s` | The successful run mounted Metadata read-write before flashing. Android booted and was subsequently reachable over ADB after the user authorized USB debugging. |

The installer checks the model, firmware, bootloader revision and unlock state before writing partitions. It accepts the TWRP version property or the explicit OrangeFox boot property. TWRP builds identified as `afaneh92` are excluded by the existing compatibility check. [Stability 1.2 clean-install results](STABILITY-1.2.md) · [Stability 1.3 kernel validation](STABILITY-1.3-KERNEL.md)

## Assemble and verify the local ZIP

The recipe takes a hash-matched Stability 1.2 key-free ZIP, the exact tested Stability 1.3 `vendor_boot` image, and the locally built MonsterROM host tools and signing inputs. The public source archive contains the recipe and patches. Supply the local firmware inputs separately. The build guide and key-free recipe describe those inputs and the host setup. [Build guide](BUILD.md) · [Key-free base installer](SHARING-STABILITY-1.2.md) · [Kernel input manifest](stability13-kernel-inputs.json)

```sh
python3 packaging/assemble-stability13.py \
  --base /inputs/Stability-1.2-KEY-FREE-LOCAL.zip \
  --vendor-boot /inputs/vendor_boot.img \
  --source /work/MonsterROM \
  --output /releases/MonsterROM-p3s-SM-G998B-Stability-1.3-RC1-LOCAL.zip
```

Keep the generated SHA-256 and verification record with the exact ZIP. Verify the ZIP on your computer before touching the phone. The inspected Chiclet TWRP and OrangeFox R12.0 recovery ramdisks both contain the OTA signing certificate used by the release recipe. Use a recovery build with a working large-ZIP reader and signature verification enabled. Stop if recovery rejects the signature or the package. The installer is a recovery ZIP.

## Clean installation in TWRP or OrangeFox

1. Back up recent files and app-managed data to a computer or other off-phone storage. Verify you can read those backups. Keep a known-good recovery and the matching Samsung stock restore package on your computer before formatting anything.
2. Boot the device-specific recovery and check its properties through recovery ADB before formatting.

   ```sh
   adb shell getprop ro.product.device
   adb shell getprop ro.boot.em.model
   adb shell getprop ro.boot.bootloader
   adb shell getprop ro.boot.rp
   adb shell getprop ro.boot.verifiedbootstate
   adb shell getprop ro.boot.vbmeta.device_state
   adb shell getprop ro.twrp.version
   adb shell getprop ro.orangefox.boot
   ```

   The first five values must be `p3s`, `SM-G998B`, `G998BXXSJHZC2`, `19`, and `orange`. The vbmeta state must be blank or `unlocked`. TWRP must return a version without `afaneh92`, or OrangeFox must return `1` for its boot property. Stop if these checks fail. In OrangeFox, leave optional boot-patching settings such as **Disable DM-Verity** and **Disable Forced Encryption** off. The installer supplies matching boot and verification images.
3. In either recovery, open **Wipe → Format Data**, type `yes`, and wait for success. If recovery asks you to restart recovery, do that before transferring the ZIP. In **Mount**, mount **Data** and **Metadata**. Before flashing, both paths must be mounted read-write from their actual device partitions, with fresh Data storage.

   On the tested OrangeFox build, Metadata was unmounted before the successful run. If `/metadata` is still unmounted on the specified SM-G998B after Format Data, mount it from recovery ADB.

   ```sh
   adb shell mount -t ext4 -o rw,nosuid,nodev,noatime /dev/block/by-name/metadata /metadata
   ```

   Check the mounts and fresh Data before copying the ZIP.

   ```sh
   adb shell "grep -E ' /(data|metadata) ' /proc/mounts"
   adb shell "test ! -e /data/system/users/0 && test ! -e /data/adb && echo FRESH_STORAGE"
   adb shell "test ! -e /metadata/vold && echo FRESH_METADATA"
   ```

   The two mount lines must each show a `/dev/block/` source, `f2fs` or `ext4`, and `rw` in the mount options. The last two commands must print `FRESH_STORAGE` and `FRESH_METADATA`. Stop if any check fails.
4. With recovery ADB connected, transfer the ZIP to `/data/media/0/` after the format. Allow enough space for the full ZIP. Keep the original copy on the computer. Compare the destination's SHA-256 to the build checksum before installing.

   ```sh
   adb shell mkdir -p /data/media/0
   adb push MonsterROM-p3s-SM-G998B-Stability-1.3-RC1-LOCAL.zip /data/media/0/
   adb shell sha256sum /data/media/0/MonsterROM-p3s-SM-G998B-Stability-1.3-RC1-LOCAL.zip
   ```

   The tested reference ZIP has SHA-256 `28fc2eec0fd690c4956bfe146c55bf7e1fa350cad50b2ede9d493ad8e88159e0`.

5. In TWRP select **Install** and pick the verified ZIP. In OrangeFox open **Files** and tap the verified ZIP. Enable **ZIP signature verification** and swipe to flash. Keep power and USB stable. Wait for a successful updater exit. If verification or installation fails, stay in recovery and copy `/tmp/recovery.log` to your computer.
6. Before the first reboot, keep Android unstarted while verifying the readback if recovery exposes the mapped partitions. Compare `system`, `vendor`, `product`, and `odm` under `/dev/block/mapper` and `boot`, `vendor_boot`, `dtbo`, `vbmeta`, and `vbmeta_system` under `/dev/block/by-name` with the build verification record. The installation leaves the existing recovery in place. Stop on unexpected readback results.
7. After a successful installation, go straight to **Reboot System**. Wait for Welcome and finish setup privately. Check normal unlock, Wi-Fi reconnect, sleep and wake, Night camera, and physical edge fit/touch in HD+ 320 dpi, FHD+ 480 dpi, and QHD+ 640 dpi. Android USB debugging and host authorization are enabled interactively when needed.

If the first boot repeatedly restarts, return to recovery and preserve its log. A previously verified compatible installer or the matching Samsung stock firmware is the rollback path. Restoring stock can require a factory reset. Restore personal data from the off-phone backup after the device boots successfully. Record the exact recovery version and result when reporting a test, and keep device serials, private logs, and backups out of public reports.
