#!/system/bin/sh
# KernelSU standalone BusyBox ash. Keep the original module ID for in-place updates.
cd "$(dirname "$0")" || exit 0
bb=/data/adb/ksu/bin/busybox
[ -x "$bb" ] || exit 0
umask 077

# Each network is independent: a missing key or an existing Wi-Fi mount left
# by an earlier soft restart must not prevent the cellular override.
apply_fallback() (
    network=$1
    key=$2
    src="/my_region/etc/${network}_network_config.xml"
    dst="$PWD/$network-fallback.xml"
    old="<$key>114.114.114.114</$key>"
    new="<$key>1.1.1.1</$key>"
    [ -f "$src" ] && [ ! -L "$src" ] || exit 0
    [ ! -L "$dst" ] && [ ! -d "$dst" ] || exit 0
    awk -v p="$src" '$5 == p { found=1 } END { exit (found || !NR) }' /proc/self/mountinfo || exit 0

    # Only accept one stock element on its own line. Skip unfamiliar XML.
    awk -v key="$key" -v old="$old" '
        /<!/ { bad=1 }
        index($0, "<" key) {
            sub(/^[[:space:]]+/, "")
            sub(/[[:space:]]+$/, "")
            if ($0 != old) bad=1
            count++
        }
        END { exit (bad || count != 1) }
    ' "$src" || exit 0

    tmp=$(mktemp "$PWD/.$network-fallback.XXXXXX") || exit 0
    trap 'rm -f "$tmp"' EXIT
    sed "s|<$key>114[.]114[.]114[.]114</$key>|$new|" "$src" > "$tmp" || exit 0
    grep -Fq "$new" "$tmp" || exit 0
    [ "$(( $(wc -c < "$tmp") + ${#old} - ${#new} ))" = "$(wc -c < "$src")" ] || exit 0
    chmod 0444 "$tmp" || exit 0
    /system/bin/chcon u:object_r:system_file:s0 "$tmp" || exit 0
    mv -f "$tmp" "$dst" || exit 0
    trap - EXIT

    /system/bin/mount -o bind "$dst" "$src" || exit 0
    if ! "$bb" mount -o remount,bind,ro "$dst" "$src" ||
       ! awk -v p="$src" '$5 == p && $6 ~ /^ro(,|$)/ { ok=1 } END { exit !ok }' /proc/self/mountinfo
    then
        /system/bin/umount "$src" || echo "Failed to detach $network DNS mount" >&2
    fi
)
apply_fallback wifi NETWORK_DEFAULT_DNS
apply_fallback cellular DEFAULT_DNS_SERVER
exit 0
