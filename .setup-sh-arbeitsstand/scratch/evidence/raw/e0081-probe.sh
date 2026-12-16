# Probe C007 (E-0081). setup.sh: kopf.sh = head -n 10358 Baseline, Funktionen unverändert. ci.sh: _ci_default_in (13619-13632),
# _ci_fill (13646-13675) und CI_AT_KEY_RE (53) per sed aus ci.sh.cur ausgeschnitten, ci_log als Ausgabe-Stub.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur
C=/opt/lancache_ng/tmp/ci.sh.cur
O=/opt/lancache_ng/tmp/e0081
{ sed -n 53p "$C"; sed -n '13619,13632p' "$C"; sed -n '13646,13675p' "$C"; } > "$O/ci-teil.sh"
cmp <(head -n 10358 "$W/setup.sh") "$W/kopf.sh" && echo "kopf.sh = head -n 10358 baseline"
docker run --rm --network none -v "$W:/r:ro" -v "$O:/o" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
ci_log() { printf "  ci_log %s\n" "$*"; }; source /o/ci-teil.sh
p1=$(printf "%s\n" A=1 A=2 B=@A@)
echo "=== P1 doppelter Schlüssel A=1, A=2, B=@A@"
echo "  setup.sh runtime_defaults_expand:"; ( runtime_defaults_expand <<< "$p1" ) | sed "s/^/    /"
( l=$(runtime_defaults_expand <<< "$p1"); printf "  setup.sh runtime_default_in A=%s B=%s\n" "$(runtime_default_in "$l" A)" "$(runtime_default_in "$l" B)" )
( _ci_fill "$p1" "$p1"; l=$REPLY; printf "  ci.sh _ci_fill:\n%s\n" "$(sed "s/^/    /" <<< "$l")"; printf "  ci.sh _ci_default_in A=%s B=%s\n" "$(_ci_default_in "$l" A)" "$(_ci_default_in "$l" B)" )
p2=$(printf "%s\n" "OPS=ops@host@example" "X=1")
echo "=== P2 Wert mit @klein@: OPS=ops@host@example"
( set +e; out=$(runtime_defaults_expand <<< "$p2" 2>&1); echo "  setup.sh rc=$? : $out" )
( _ci_fill "$p2" "$p2"; echo "  ci.sh rc=$? : $(tr "\n" " " <<< "$REPLY")" )
echo "=== P3 setup.sh-Leser auf der echten SOT -> /o/setup-lesung.txt"
for p in "value gid runtime" "value compose_file runtime" "value docker_daemon_json runtime" "value docker_userland_proxy runtime" "value compose_keys runtime" "value install_channel release" "value tag_final release" "value tag_prerelease release" "value tag_commit release" "value registry release" "value promote_lock_ref release" "value install_lock_tries release" "value install_lock_poll_seconds release" "value setup_required_repairs validation" "list secret_generators runtime" "list state_dir_keys runtime" "list quickstart_volume_keys runtime" "list quickstart_path_keys runtime" "list quickstart_bundle_copies runtime" "list quickstart_volumes_kept runtime" "list managed_secrets runtime" "list defaults runtime" "list archive_compressors runtime"; do
  set -- $p; printf "### %s.%s\n" "$3" "$2"; ( lancache_sot_read "$1" "$2" "$3" ) 2>&1
done > /o/setup-lesung.txt; echo "  rc=$? Zeilen=$(wc -l < /o/setup-lesung.txt)"
echo "=== P4 YAML-Varianten im Leser lancache_sot_read"
LANCACHE_SOT_TEXT=$(printf "%s\n" "runtime:" "  a: 5 # Kommentar" "  b: '"'"'x'"'"'" "  c: [eins, zwei]" "  d:" "    - eins # Kommentar" "  e:" "    - \"x y\"")
printf "%s\n" "$LANCACHE_SOT_TEXT" > /o/varianten.yml
for p in "value a" "value b" "list c" "list d" "list e"; do set -- $p; printf "  %s.%s -> [%s]\n" "$1" "$2" "$( (lancache_sot_read $1 $2 runtime) 2>&1 | tr "\n" "|")"; done
' 2>&1
echo "=== P3 Vergleich mit yq (mikefarah $(yq --version | grep -o "v[0-9.]*")) auf derselben SOT"
S=$W/.github/yaml/build-manifest.yml
while IFS= read -r line; do
  case "$line" in "### "*) cur=${line#\#\#\# }; printf "### %s\n" "$cur";; esac
done < "$O/setup-lesung.txt" > /dev/null
awk '/^### /{k=substr($0,5); next} {print k "\t" $0}' "$O/setup-lesung.txt" > "$O/setup.tsv"
for k in $(cut -f1 "$O/setup.tsv" | sort -u); do
  yq -r ".${k} | (select(tag == \"!!seq\") | .[]) // ." "$S" | sed "s|^|$k\t|"
done > "$O/yq.tsv"
sort "$O/setup.tsv" > "$O/a"; sort "$O/yq.tsv" > "$O/b"
echo "  Zeilen setup.sh=$(wc -l < "$O/a") yq=$(wc -l < "$O/b")"; diff "$O/a" "$O/b" && echo "  gleich (alle gelesenen Schlüssel)"
echo "=== P4 yq auf denselben Varianten"
for k in a b c d e; do printf "  runtime.%s -> [%s]\n" "$k" "$(yq -r ".runtime.$k | (select(tag == \"!!seq\") | .[]) // ." "$O/varianten.yml" | tr "\n" "|")"; done
