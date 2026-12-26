#!/usr/bin/env bash
# Bangun ulang data/locations.tsv.gz dari GeoNames.
# Sumber:
#   cities15000.zip  https://download.geonames.org/export/dump/cities15000.zip
#   countryInfo.txt  https://download.geonames.org/export/dump/countryInfo.txt
# Lisensi data GeoNames: CC BY 4.0 (https://www.geonames.org/).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${1:-$SCRIPT_DIR/../data/locations.tsv.gz}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

curl -fsSL --connect-timeout 10 --max-time 300 -o "$WORK/cities15000.zip" \
    https://download.geonames.org/export/dump/cities15000.zip
curl -fsSL --connect-timeout 10 --max-time 60 -o "$WORK/countryInfo.txt" \
    https://download.geonames.org/export/dump/countryInfo.txt
unzip -q -o "$WORK/cities15000.zip" -d "$WORK"

TMP="$WORK/locations.tsv"

# Format:
# C <country>
# A <alias> <canonical country>
# L <city> <country> <timezone> <population>
{
    printf 'A\tKSA\tSaudi Arabia\t\t\n'
    printf 'A\tUK\tUnited Kingdom\t\t\n'
    printf 'A\tUSA\tUnited States\t\t\n'
    printf 'A\tUS\tUnited States\t\t\n'
    printf 'A\tUAE\tUnited Arab Emirates\t\t\n'
    printf 'A\tHolland\tNetherlands\t\t\n'

    awk -F'\t' 'BEGIN{OFS="\t"} !/^#/ && NF>4 {print "C", $5, $5, "", ""}' "$WORK/countryInfo.txt"

    awk -F'\t' '
        BEGIN { OFS="\t" }
        FILENAME==ARGV[1] && !/^#/ && NF>4 { country[$1]=$5; next }
        FILENAME==ARGV[2] {
            name=$2; cc=$9; tz=$18; pop=$15+0
            if (!(cc in country) || name=="" || tz=="") next
            key=name SUBSEP cc SUBSEP tz
            if (!(key in best) || pop>best[key]) {
                best[key]=pop
                cname[key]=country[cc]
                city[key]=name
                countryname[key]=country[cc]
                timezone[key]=tz
            }
        }
        END {
            for (key in best) {
                print "L", city[key], countryname[key], timezone[key], best[key]
            }
        }
    ' "$WORK/countryInfo.txt" "$WORK/cities15000.txt"
} > "$TMP"

mkdir -p "$(dirname "$OUT")"
gzip -9 -n -c "$TMP" > "$OUT"
echo "Wrote $OUT ($(gzip -dc "$OUT" | wc -l) rows)"
