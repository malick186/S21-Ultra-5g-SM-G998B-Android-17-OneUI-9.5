#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

if (( $# != 5 )); then
    echo "Usage: $0 KERNEL_SOURCE BASELINE_OUT BUILD_OUT CLANG_ROOT ARTIFACT_DIR" >&2
    exit 2
fi

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source_dir=$(realpath -e -- "$1")
baseline=$(realpath -e -- "$2")
build_dir=$(realpath -m -- "$3")
clang_root=$(realpath -e -- "$4")
artifacts=$(realpath -m -- "$5")
pin=113ce9d986f74e1526981324ec164e4d90930071
wifi=drivers/net/wireless/broadcom/bcmdhd_101_18/dhd_bcm4389
pcie=drivers/pci/controller/dwc/pcie-exynos-host-v0
logging_patch="$repo/patches/p3s-stability13-wifi-pcie-logging.patch"

test "$source_dir" != "$build_dir"
test "$baseline" != "$build_dir"
test "$baseline" != "$artifacts"
test "$(git -C "$source_dir" rev-parse HEAD)" = "$pin"
verify_hash() {
    printf '%s  %s\n' "$1" "$2" | sha256sum -c -
}
verify_hash f636d8a7f90dbd424629679cc1a0c5dec5c2876fe98e40f16c1d7357befa423d "$repo/patches/kernel.patch"
verify_hash be8cbdfcddaf3a5f2d793ce2209f4685f3263a7c922ec467970d9cb77ea4b536 "$logging_patch"
verify_hash fddd29aedb9eaeb3afd8f679f7d0ffb38ad24d10acd094aa5401b0b0d50023a3 "$baseline/.config"
verify_hash 259a048f6745184d049b84a80ed2f5298794f8f41c0b5509d3d0b164910e1404 "$baseline/Module.symvers"
verify_hash b50deb7c48633d03c02b15b6508d79768027e80422265d7a4a7f2f13d2f01d97 "$clang_root/bin/clang"
verify_hash 96473352cecb545fd039e3291771f7ae78f8a7a48d16703cb19d60b5379999b6 "$clang_root/bin/clang-22"
verify_hash bf4d087bf08a2dee5e891fe570c793a8e9e8f92599f33c1edf95a28b173b55c8 "$clang_root/bin/ld.lld"
verify_hash 969a5b001021d521b204d5c963d3347fc0dc5032a3870525de86f964caafeabe "$clang_root/bin/llvm-strip"

tmp=$(mktemp -d)
trap 'rm -r -- "$tmp"' EXIT
export GIT_INDEX_FILE="$tmp/index"
git -C "$source_dir" read-tree "$pin"
git -C "$source_dir" apply --cached "$repo/patches/kernel.patch" "$logging_patch"
git -C "$source_dir" diff --exit-code --no-ext-diff
unset GIT_INDEX_FILE

mkdir -p -- "$build_dir" "$artifacts"
for input in .config Module.symvers; do
    if [[ -e "$build_dir/$input" ]]; then
        cmp "$baseline/$input" "$build_dir/$input"
    else
        cp -- "$baseline/$input" "$build_dir/$input"
    fi
done

export PATH="$clang_root/bin:$source_dir/build/bin:$PATH"
export KBUILD_BUILD_USER=unica KBUILD_BUILD_HOST=kernel-builder KBUILD_BUILD_VERSION=1
export KBUILD_BUILD_TIMESTAMP='Mon Oct 26 19:53:18 UTC 2026'
export PLATFORM_VERSION=12 ANDROID_MAJOR_VERSION=s TARGET_SOC=universal2100
export SKIP_FIPS_CRYPTO_INTEGRITY=1 SKIP_EXYNOS_FMP_INTEGRITY=1
unset KBUILD_EXTMOD KBUILD_EXTRA_SYMBOLS KBUILD_MODPOST_WARN KBUILD_MODPOST_NOFINAL

# The in-tree single-target rule sends only the requested objects to modpost.
# Load the pinned dependency CRCs and regenerate both modules' own exports.
# -i reads the baseline without switching modpost into external-module mode.
awk -F '\t' -v wifi="$wifi" -v pcie="$pcie" '$3 != wifi && $3 != pcie' \
    "$baseline/Module.symvers" > "$tmp/dependencies.symvers"
modpost="scripts/mod/modpost -m -i $tmp/dependencies.symvers -o $tmp/result.symvers -s -T -"
if grep -qx 'CONFIG_MODULE_SRCVERSION_ALL=y' "$build_dir/.config"; then
    modpost="$modpost -a"
fi
if ! grep -qx 'CONFIG_SECTION_MISMATCH_WARN_ONLY=y' "$build_dir/.config"; then
    modpost="$modpost -E"
fi
make -C "$source_dir" -j "${JOBS:-4}" O="$build_dir" "MODPOST=$modpost" \
    CC=clang LD=ld.lld LLVM=1 LLVM_IAS=1 ARCH=arm64 USE_THINLTO_CACHE=0 \
    CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
    "$wifi.ko" "$pcie.ko"

cmp "$baseline/.config" "$build_dir/.config"
cmp "$baseline/Module.symvers" "$build_dir/Module.symvers"
cmp "$baseline/include/config/kernel.release" "$build_dir/include/config/kernel.release"
LC_ALL=C sort "$baseline/Module.symvers" > "$tmp/expected.sorted"
LC_ALL=C sort "$tmp/result.symvers" > "$tmp/actual.sorted"
cmp "$tmp/expected.sorted" "$tmp/actual.sorted"

for module in "$wifi" "$pcie"; do
    old="$baseline/$module.ko"
    new="$build_dir/$module.ko"
    test "$(modinfo -F intree "$new")" = Y
    for property in name vermagic depends; do
        test "$(modinfo -F "$property" "$new")" = "$(modinfo -F "$property" "$old")"
    done
    modprobe --dump-modversions "$old" | LC_ALL=C sort > "$tmp/old.imports"
    modprobe --dump-modversions "$new" | LC_ALL=C sort > "$tmp/new.imports"
    test -s "$tmp/old.imports"
    cmp "$tmp/old.imports" "$tmp/new.imports"
    stripped="$tmp/${module##*/}.ko"
    llvm-strip --strip-debug -o "$stripped" "$new"
    test "$(modinfo -F intree "$stripped")" = Y
    printf '%s intree=Y imported_crcs=%s\n' "${module##*/}" "$(wc -l < "$tmp/new.imports")"
done
for module in dhd_bcm4389 pcie-exynos-host-v0; do
    install -m 0644 "$tmp/$module.ko" "$artifacts/$module.ko"
done
(cd "$artifacts" && sha256sum dhd_bcm4389.ko pcie-exynos-host-v0.ko > modules.sha256)
