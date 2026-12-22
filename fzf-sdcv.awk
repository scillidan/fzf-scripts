BEGIN {
    RS = ""
    FS = "\n"
}
{
    kept = 0
    delete lines
    for (i = 1; i <= NF; i++) {
        line = $i
        sub(/\r$/, "", line)
        if (line ~ /^save to cache /) continue
        if (line ~ /^Found [0-9]+ items?, similar to/) continue
        if (line ~ /^-->/) continue
        if (kept == 0 && line ~ /^[[:space:]]*$/) continue
        lines[++kept] = line
    }
    while (kept > 0 && lines[kept] ~ /^[[:space:]]*$/) kept--
    if (kept > 0) {
        if (printed) print ""
        for (i = 1; i <= kept; i++) print lines[i]
        printed = 1
    }
}
