# Input is BusyBox od -An -v -tu1. Match the 082 file format and mt7921/soc.c.
{ for (i = 1; i <= NF; i++) byte[n++] = $i + 0 }
END {
    if (n != 6146 || byte[4] % 2) exit 1
    for (i = 4; i < 10; i++) mac += byte[i]
    if (!mac) exit 1
    start = 0
    pos = 256
    while (pos + 3 <= n) {
        id = byte[pos]
        len = byte[pos + 1] + 256 * byte[pos + 2]
        if (!id && !len) break
        pos += len + 3
        if (pos > n || pos - start > 1500) exit 1
        if (id == 7 || id == 8 || id == 9 || id == 21 || id >= 128)
            phy += len + 3
        if (phy > 512) exit 1
        start = pos
    }
    if (!start || !phy) exit 1
}
