# C007 Nachsuche 5 (nach Advisor): ci.sh-Backpfad, Rust-Auflösung, Schema-Block in setup.sh, Hilfe/Fehlertexte mit SOT-Regeln
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
S=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/.github/yaml/build-manifest.yml
RS=/opt/lancache_ng/tmp/lng.rs
CI=/opt/lancache_ng/tmp/ci.sh.cur
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B S RS CI
s 'sed -n "13606,13632p;13646,13675p" "$CI"'
s 'sed -n "14286,14300p;14326,14335p;14380,14440p" "$CI"'
s 'grep -n "_ci_runtime_defaults\b\|_ci_runtime_default\b\|_ci_default_in\b" "$CI" | cut -c1-150'
s 'sed -n "2910,2935p;3495,3600p;3850,3875p" "$RS"'
s 'grep -n "fn expand_default\|expand_default(\|fn effective\|effective(" "$RS" | cut -c1-150'
s 'grep -n "schema" "$B" | cut -c1-150'
s 'grep -cn "^  schema:" "$S"; grep -n "^  schema:" "$S"'
s 'grep -n "runtime schema\|schema runtime\|schema blocklist" "$B" | cut -c1-150'
s 'grep -nE "only|must be|one of|use one of|allowed|at most|at least" "$B" | grep -E "[A-Z_]{4,}=|[A-Z_]{6,}" | grep -v "^\s*[0-9]*:\s*#" | cut -c1-170'
s 'sed -n "8088,8095p" "$B"'
s 'grep -n "AUTO_UPDATE_TIMER_CALENDAR" "$S" "$RS" "$CI" | cut -c1-170'
