#!/usr/bin/env bash
# Pengujian saran lokasi dan klasifikasi error sholat-sync tanpa jaringan.

set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

export HOME="$TMP/home"
mkdir -p "$HOME/.config/sholat" "$TMP/bin"

PASS=0
FAIL=0

ok() {
    PASS=$((PASS + 1))
    echo "✓ $1"
}

fail() {
    FAIL=$((FAIL + 1))
    echo "✗ $1"
    if [[ -n "${2:-}" ]]; then
        printf '  %s\n' "$2"
    fi
}

assert_eq() {
    local name="$1" expected="$2" actual="$3"
    if [[ "$expected" == "$actual" ]]; then
        ok "$name"
    else
        fail "$name" "expected='$expected' actual='$actual'"
    fi
}

assert_contains() {
    local name="$1" needle="$2" haystack="$3"
    if [[ "$haystack" == *"$needle"* ]]; then
        ok "$name"
    else
        fail "$name" "output tidak mengandung '$needle': $haystack"
    fi
}

# --- Mock curl -------------------------------------------------------------
cat > "$TMP/bin/curl" <<'EOF'
#!/usr/bin/env bash
out=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        -o) out="$2"; shift 2 ;;
        --connect-timeout|--max-time|-w) shift 2 ;;
        -*) shift ;;
        *) shift ;;
    esac
done

case "${MOCK_MODE:-ok}" in
    ok)
        cp "$MOCK_OK_FILE" "$out"
        printf '200'
        ;;
    normalization_bad)
        cp "$MOCK_BAD_FILE" "$out"
        printf '200'
        ;;
    geocoding)
        printf '%s' '{"code":503,"status":"SERVER_ERROR","data":"Geocoding is temporarily unavailable. Please try again later."}' > "$out"
        printf '503'
        ;;
    not_found)
        printf '%s' '{"code":404,"status":"RESOURCE_NOT_FOUND","data":"Not found."}' > "$out"
        printf '404'
        ;;
    invalid_json)
        printf '%s' '<html>bad gateway</html>' > "$out"
        printf '200'
        ;;
    incomplete)
        printf '%s' '{"code":200,"status":"OK","data":[{"timings":{"Fajr":"05:00"},"date":{"gregorian":{"date":"01-01-2026"}},"meta":{"timezone":"Asia/Riyadh"}}]}' > "$out"
        printf '200'
        ;;
    network)
        echo "curl: (7) Failed to connect" >&2
        exit 7
        ;;
    timeout)
        echo "curl: (28) Operation timed out" >&2
        exit 28
        ;;
    server_error)
        printf '%s' '{"code":503,"status":"SERVER_ERROR","data":"upstream down"}' > "$out"
        printf '503'
        ;;
esac
EOF
chmod +x "$TMP/bin/curl"
export PATH="$TMP/bin:$PATH"

YEAR="$(date +%Y)"
MONTH="$(date +%m)"
MONTH_NUM="$((10#$MONTH))"
MONTH_PAD="$(printf '%02d' "$MONTH_NUM")"

jq -n --arg y "$YEAR" --arg m "$MONTH_PAD" '
    {
      code: 200,
      status: "OK",
      data: [
        range(1; 29) as $d
        | {
            timings: {
              Fajr: "05:00 (+03)",
              Sunrise: "06:00 (+03)",
              Dhuhr: "12:00 (+03)",
              Asr: "15:00 (+03)",
              Maghrib: "18:00 (+03)",
              Isha: "19:00 (+03)"
            },
            date: {
              gregorian: {
                date: ((if $d < 10 then "0\($d)" else "\($d)" end) + "-" + $m + "-" + $y)
              }
            },
            meta: {
              timezone: "Asia/Riyadh",
              method: { id: 4 }
            }
          }
      ]
    }
' > "$TMP/ok.json"
sed 's/05:00 (+03)/xx:xx (+03)/g' "$TMP/ok.json" > "$TMP/bad.json"

write_config() {
    local city="$1" country="$2" tz="${3:-}"
    {
        printf 'PROVIDER=%q\n' "aladhan"
        printf 'LOCATION_NAME=%q\n' "$city"
        printf 'COUNTRY=%q\n' "$country"
        printf 'TIMEZONE=%q\n' "$tz"
        printf 'CALCULATION_METHOD=%q\n' "4"
        printf 'ASR_SCHOOL=%q\n' "0"
    } > "$HOME/.config/sholat/config"
}

run_sync() {
    local mode="$1"; shift
    MOCK_MODE="$mode" \
    MOCK_OK_FILE="$TMP/ok.json" \
    MOCK_BAD_FILE="$TMP/bad.json" \
    SHOLAT_SYNC_RETRIES=1 \
    SHOLAT_RETRY_DELAY=0 \
    SHOLAT_SYNC_COOLDOWN=0 \
    "$ROOT/sholat-sync" --months 1 "$@" >"$TMP/out" 2>&1
}

# --- Tests: saran lokasi ---------------------------------------------------
source "$ROOT/sholat-common"
out="$(sholat_suggest country "Saud Arab" "" 5 | head -1)"
assert_eq "saran negara typo" "Saudi Arabia" "$out"

out="$(sholat_suggest city "Madin" "Saudi Arabia" 5 | head -1)"
assert_eq "saran kota typo" $'Madinah\tSaudi Arabia\tAsia/Riyadh' "$out"

# --- Tests: error classification ------------------------------------------
rm -rf "$HOME/.cache"

write_config "Nowhere" "Invalidland" ""
MOCK_MODE=geocoding "$ROOT/sholat-sync" --months 1 >"$TMP/out" 2>&1
rc=$?
assert_eq "geocoding exit code" "4" "$rc"
assert_contains "geocoding pesan" "LOCATION_UNRESOLVED" "$(cat "$TMP/out")"

write_config "Nowhere" "Invalidland" ""
run_sync not_found
rc=$?
assert_eq "404 exit code" "6" "$rc"
assert_contains "404 pesan" "API_HTTP_ERROR" "$(cat "$TMP/out")"

write_config "Nowhere" "Invalidland" ""
run_sync invalid_json
rc=$?
assert_eq "JSON rusak exit code" "6" "$rc"
assert_contains "JSON rusak pesan" "API_RESPONSE_INVALID" "$(cat "$TMP/out")"

write_config "Nowhere" "Invalidland" ""
run_sync incomplete
rc=$?
assert_eq "bulan tidak lengkap exit code" "7" "$rc"
assert_contains "bulan tidak lengkap pesan" "INCOMPLETE_MONTH" "$(cat "$TMP/out")"

write_config "Nowhere" "Invalidland" ""
run_sync network
rc=$?
assert_eq "network error exit code" "5" "$rc"
assert_contains "network error pesan" "NETWORK_ERROR" "$(cat "$TMP/out")"

write_config "Nowhere" "Invalidland" ""
run_sync timeout
rc=$?
assert_eq "timeout exit code" "5" "$rc"
assert_contains "timeout pesan" "TIMEOUT" "$(cat "$TMP/out")"

write_config "Nowhere" "Invalidland" ""
run_sync server_error
rc=$?
assert_eq "server error exit code" "6" "$rc"
assert_contains "server error pesan" "API_SERVER_ERROR" "$(cat "$TMP/out")"

write_config "Nowhere" "Invalidland" ""
run_sync normalization_bad
rc=$?
assert_eq "normalization error exit code" "7" "$rc"
assert_contains "normalization error pesan" "NORMALIZATION_ERROR" "$(cat "$TMP/out")"

# --- Tests: success + cache preservation ----------------------------------
rm -rf "$HOME/.cache"
write_config "Madinah" "Saudi Arabia" ""
run_sync ok
rc=$?
assert_eq "sync sukses exit code" "0" "$rc"
cache_file="$HOME/.cache/sholat/aladhan-madinah-saudi-arabia-m4-s0/${YEAR}-${MONTH_PAD}.json"
if [[ -f "$cache_file" ]]; then
    ok "cache bulan berjalan tersimpan"
else
    fail "cache bulan berjalan tersimpan" "tidak ditemukan: $cache_file"
fi

before="$(sha256sum "$cache_file" 2>/dev/null | awk '{print $1}')"
run_sync normalization_bad --force
rc=$?
after="$(sha256sum "$cache_file" 2>/dev/null | awk '{print $1}')"
assert_eq "force gagal exit code" "7" "$rc"
assert_eq "cache lama tetap utuh saat force gagal" "$before" "$after"

run_sync network
rc=$?
assert_eq "offline dengan cache valid exit code" "0" "$rc"

echo
echo "Lulus: $PASS, Gagal: $FAIL"
(( FAIL == 0 ))
