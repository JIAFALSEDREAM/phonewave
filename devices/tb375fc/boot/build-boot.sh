#!/bin/bash
# Package a TB375FC kernel and its module EROFS in the stock 082 boot format.
set -euo pipefail
umask 077

usage() {
    echo "usage: KERNEL_SRC=/path/to/linux-perpetua $0 [PROFILE] OBJECT_DIR FIRMWARE_DIR STOCK_BOOT AVB_KEY NEW_OUTPUT_DIR" >&2
    echo "profiles: --public (default), --public-droidloom, --public-droidloom-keyboard, --public-droidloom-keyboard-peripherals" >&2
    exit 2
}

profile=--public
if [[ ${1:-} == --* ]]; then
    profile=$1
    shift
fi
case $profile in
    --public|--public-droidloom|--public-droidloom-keyboard|--public-droidloom-keyboard-peripherals) ;;
    *) usage ;;
esac
(( $# == 5 )) || usage

here=$(dirname "$(realpath "$0")")
kernel=$(realpath -e "${KERNEL_SRC:?path to the TB375FC linux-perpetua checkout}")
packer=$kernel/devices/boot/android-gki
test -x "$packer"
obj=$(realpath -e "$1")
firmware=$(realpath -e "$2")
stock=$(realpath -e "$3")
key=$(realpath -e "$4")
out=$(realpath -m "$5")
test ! -e "$out"

printf '%s  %s\n' 1dd83dbf780847e8afbdb61dc2987adb4cc93539a3145e253bab638663171d96 "$stock" | sha256sum -c -
rel=$(cat "$obj/include/config/kernel.release")
[[ $rel =~ ^[a-zA-Z0-9._+-]+-tb375fc-mobile$ ]]
for option in 'CONFIG_INITRAMFS_SOURCE=""' 'CONFIG_EXTRA_FIRMWARE=""' \
    'CONFIG_BUILTIN_DTB_NAME="mediatek/mt6897-lenovo-tb375fc-denial-mobile"' \
    CONFIG_BLK_DEV_INITRD=y CONFIG_MT7921_SOC=y CONFIG_SWAP=y CONFIG_ZRAM_BACKEND_ZSTD=y; do
    grep -Fxq "$option" "$obj/.config"
done

extra=()
if [[ $profile == --public-droidloom* ]]; then
    for option in NET_NS NF_TABLES_INET NF_TABLES_IPV4 NF_NAT_MASQUERADE; do
        grep -Fxq "CONFIG_$option=y" "$obj/.config"
    done
    extra+=(veth nf_defrag_ipv4 nf_defrag_ipv6 nf_conntrack nf_nat nf_tables nft_ct nft_chain_nat nft_masq)
fi
if [[ $profile == --public-droidloom-keyboard* ]]; then
    extra+=(hid-generic)
fi
if [[ $profile == --public-droidloom-keyboard-peripherals ]]; then
    extra+=(usbhid fuse)
fi

work=$(mktemp -d "$(dirname "$out")/.tb375fc-boot.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
result=$work/output
mkdir "$result"
mods="$work/modules/lib/modules/$rel"
python3 "$here/stage-modules.py" "$obj" "$mods" "${extra[@]}"
cp "$obj/modules.builtin" "$obj/modules.builtin.modinfo" "$mods/"
depmod -b "$work/modules" "$rel"

# Stage named files only and check the bytes that will be embedded.
inputs=$here/firmware
while read -r digest path; do
    install -Dm644 "$firmware/$path" "$mods/firmware/$path"
done < "$inputs/public.sha256"
(cd "$mods/firmware" && sha256sum -c "$inputs/public.sha256")
install -d -m755 "$mods/firmware/mediatek" "$mods/firmware/lenovo/tb375fc"
install -Dm755 -t "$mods/libexec" "$inputs/"{stock-firmware,wifi-firmware,vendor-firmware}
install -m644 -t "$mods/libexec" "$inputs/"{validate.awk,vendor.sha256}
install -Dm644 -t "$mods/licenses" "$inputs/licenses/"*
while read -r digest name; do
    case "$name" in
        aw883xx_*) path=lenovo/tb375fc/$name ;;
        *) path=$name ;;
    esac
    ln -s "/run/tb375fc-vendor/$name" "$mods/firmware/$path"
done < "$inputs/vendor.sha256"

# mkfs.erofs preserves modes even though --all-root sets ownership.
find "$work/modules/lib/modules" -type d -exec chmod 0755 {} +
chmod 0644 "$mods"/modules.*
image=$obj/arch/arm64/boot/Image
boot=$result/boot.img
tail=$result/modules.erofs
mkfs.erofs -U 95cade20-4ced-4f58-9705-820762783b2f --all-root -T 1794952800 -zlz4hc "$tail" "$work/modules/lib/modules"
"$packer" boot "$stock" "$image" "$boot" --lz4 --tail "$tail"

# LK's tested development AVB signature uses these 082 properties.
avbtool erase_footer --image "$boot"
avbtool add_hash_footer --image "$boot" --partition_size "$(stat -c%s "$stock")" \
    --partition_name boot --hash_algorithm sha256 --algorithm SHA256_RSA2048 --key "$key" \
    --salt 6dfae45f972237eff35149ef5492ebe0d321976a1d4b1bf435edf788e25049b6 \
    --prop 'com.android.build.boot.os_version:14' \
    --prop 'com.android.build.boot.fingerprint:alps/TB375FC_PRC/TB375FC:15/AP3A.240905.015/ZUXOS_1.1.04.082_250624_PRC:user/release-keys' \
    --prop 'com.android.build.boot.security_patch:2024-04-05'
avbtool verify_image --image "$boot" --key "$key"
unpack_bootimg --boot_img "$boot" --out "$work/unpacked" > "$result/header.txt"
lz4 -qdc "$work/unpacked/kernel" | cmp - "$image"
bytes=$(stat -c%s "$work/unpacked/kernel")
offset=$((4096 + (bytes + 4095) / 4096 * 4096))
cmp -i "$offset:0" -n "$(stat -c%s "$tail")" "$boot" "$tail"
test "$(stat -c%s "$boot")" = 67108864
(cd "$result" && sha256sum boot.img modules.erofs > SHA256SUMS)

mkdir "$out"
mv -T "$result" "$out"
