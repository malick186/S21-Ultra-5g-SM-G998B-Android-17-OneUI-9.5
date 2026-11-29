"""Assemble and verify the local SM-G998B Stability 1.3 release candidate."""

import argparse
from copy import copy, deepcopy
import hashlib
import importlib.util
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile


HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("key_free", HERE / "sanitize-stability12.py")
key_free = importlib.util.module_from_spec(spec)
spec.loader.exec_module(key_free)
assembler = key_free.assembler
KERNEL = json.loads((HERE.parent / "docs/stability13-kernel-inputs.json").read_text())
BASE_SHA256 = "63a1f136d86bb7926ad112943bde6ddbe45bc6ca030710ffa4459503a0922eb1"
BASE_BYTES = 8688686807
KEY_FREE_ODM_SHA256 = "962ca755af108003f0739687d648e25ed023557a1a27b30b4e7b3979ab10e94a"
VENDOR_BOOT = "vendor_boot.img"
TWRP_GUARD = 'getprop("ro.twrp.version") != "" || abort("E3000: A separately validated custom recovery is required.");'
RECOVERY_GUARD = (
    '(getprop("ro.twrp.version") != "" || getprop("ro.orangefox.boot") == "1") || '
    'abort("E3000: SM-G998B TWRP or OrangeFox recovery required.");'
)


def assemble(base, vendor_boot, source, output):
    checksum = output.with_suffix(".zip.sha256")
    proof = output.with_suffix(".verification.json")
    for path in (output, checksum, proof):
        if path.exists() or path.is_symlink():
            raise FileExistsError(path)
    assembler.check_file(base, BASE_SHA256, BASE_BYTES)
    image_hash = KERNEL["device_tested_vendor_boot_sha256"]
    image_size = KERNEL["device_tested_vendor_boot_bytes"]
    assembler.check_file(vendor_boot, image_hash, image_size)

    tools = source / "out/tools/bin"
    security = source / "security"
    cert = security / "aosp_testkey.x509.pem"
    pins = deepcopy(assembler.PINS)
    manifest = pins["manifest"]
    manifest.update(
        version="stability-1.3-rc1-local",
        kernel="Stability 1.2 boot kernel with tested Stability 1.3 in-tree Wi-Fi and PCIe modules",
        vendor_boot_sha256=image_hash,
        personalized_adb_public_key=False,
        adb_enabled_by_installer=False,
        full_clean_installer_device_tested=False,
        recovery="SM-G998B TWRP or OrangeFox; the complete RC1 clean flash is pending",
    )
    manifest["images"]["odm"]["sha256"] = KEY_FREE_ODM_SHA256
    entries = pins["entry_sha256"]
    entries[VENDOR_BOOT] = image_hash
    with tempfile.TemporaryDirectory(prefix="build-", dir=output.parent) as directory:
        scratch = Path(directory)
        unsigned, signed = scratch / "unsigned.zip", scratch / "signed.zip"
        staged_image = scratch / VENDOR_BOOT
        shutil.copyfile(vendor_boot, staged_image)
        assembler.check_file(staged_image, image_hash, image_size)
        subprocess.run(
            [tools / "avbtool", "verify_image", "--image", staged_image,
             "--key", security / "avb/testkey_rsa4096.pem"],
            check=True,
        )
        with zipfile.ZipFile(base) as archive, zipfile.ZipFile(unsigned, "w", allowZip64=True) as result:
            updater = key_free.replace_once(
                archive.read(assembler.UPDATER).decode(), "Stability 1.2", "Stability 1.3 RC1"
            )
            updater = key_free.replace_once(updater, "stability 1.2", "Stability 1.3 RC1")
            updater = key_free.replace_once(updater, TWRP_GUARD, RECOVERY_GUARD)
            changes = {
                assembler.UPDATER: updater.encode(),
                "build_info.txt": key_free.replace_once(
                    archive.read("build_info.txt").decode(),
                    "STABILITY-1.2-KEY-FREE-LOCAL", "STABILITY-1.3-RC1-LOCAL"
                ).encode(),
                "STABILITY_BUILD.json": (json.dumps(manifest, indent=2) + "\n").encode(),
            }
            for entry in archive.infolist():
                name = entry.filename
                if name == assembler.CERT_ENTRY:
                    continue
                if name in changes:
                    entries[name] = hashlib.sha256(changes[name]).hexdigest()
                    result.writestr(copy(entry), changes[name])
                else:
                    stream = staged_image.open("rb") if name == VENDOR_BOOT else archive.open(entry)
                    with stream, result.open(copy(entry), "w", force_zip64=entry.file_size >= 2**31) as dest:
                        shutil.copyfileobj(stream, dest, assembler.BUFFER)
        print("Archive assembled; signing with the matching recovery test certificate", flush=True)
        key_free.sign_archive(tools, cert, security / "aosp_testkey.pk8", unsigned, signed)
        unsigned.unlink()
        assembler.verify_archive(signed, cert, scratch, pins)
        with signed.open("rb") as stream:
            digest, size = assembler.sha256(stream)
        receipt = {
            "archive": output.name,
            "sha256": digest,
            "bytes": size,
            "base_sha256": BASE_SHA256,
            "manifest": manifest,
            "entry_sha256": entries,
        }
        checksum_stage = scratch / checksum.name
        proof_stage = scratch / proof.name
        checksum_stage.write_text(f"{digest}  {output.name}\n")
        proof_stage.write_text(json.dumps(receipt, indent=2) + "\n")
        signed.rename(output)
        checksum_stage.rename(checksum)
        proof_stage.rename(proof)
        print(f"{digest}  {output.name}", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", required=True, type=Path, help="pinned local key-free Stability 1.2 ZIP")
    parser.add_argument("--vendor-boot", required=True, type=Path, help="pinned local in-tree test image")
    parser.add_argument("--source", required=True, type=Path, help="MonsterROM tree with built Linux host tools")
    parser.add_argument("--output", required=True, type=Path, help="new ZIP path in an existing local directory")
    args = parser.parse_args()
    assemble(args.base, args.vendor_boot, args.source, args.output)
