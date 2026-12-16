# Probe C007 Teil 2: lancache_release_rows (setup.sh, unverändert aus kopf.sh) gegen yq auf derselben SOT
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur; O=/opt/lancache_ng/tmp/e0081; S=$W/.github/yaml/build-manifest.yml
docker run --rm --network none -v "$W:/r:ro" -v "$O:/o" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || exit 1
for k in channel release ref source former retired; do lancache_release_rows "$k" | sed "s/^/$k /"; done' > "$O/rel-setup.txt"; echo "setup rc=$? Zeilen=$(wc -l < "$O/rel-setup.txt")"
{ yq -r '.release.channels | keys | .[] | "channel " + .' "$S"
  yq -r '.release.channels | to_entries | .[] | select(.value.release_tags == true) | "release " + .key' "$S"
  yq -r '.release.channels | to_entries | .[] | select(.value | has("ref")) | "ref " + .key + " " + .value.ref' "$S"
  yq -r '.release.channels | to_entries | .[] | select(.value | has("source_ref")) | "source " + .key + " " + .value.source_ref' "$S"
  yq -r '.release.channels | to_entries | .[] | .key as $c | (.value.former_names // [])[] | "former " + . + " " + $c' "$S"
  yq -r '(.release.retired_channels // {}) | to_entries | .[] | "retired " + .key + " " + (.value | tostring)' "$S"
} > "$O/rel-yq.txt"; echo "yq Zeilen=$(wc -l < "$O/rel-yq.txt")"
diff <(sort "$O/rel-setup.txt") <(sort "$O/rel-yq.txt") && echo "gleich"
echo "--- Formen im release-Block (Flow-Listen, Anführungszeichen, Kommentare am Zeilenende)"
awk '/^[^ #]/{t=$0} t ~ /^release:/' "$S" | grep -nE "\[|'|\"| #" | cut -c1-120
