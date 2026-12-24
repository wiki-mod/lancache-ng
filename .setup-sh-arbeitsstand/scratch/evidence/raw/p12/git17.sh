[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
# What: drives require_usable_checkout with and without git
# Why: H17 needs the real functions, not a copy
v=$1; mkdir -p /r /b && cd /r && git init -q . && git -c user.name=a -c user.email=a@b commit -q --allow-empty -m a && git tag v9.8.7
for d in /usr/local/bin /usr/bin /bin /usr/sbin /sbin; do for f in "$d"/*; do n=${f##*/}; [ "$n" = git ] || [ -e "/b/$n" ] || ln -s "$f" "/b/$n"; done; done 2>/dev/null
python3 -I - "$v" <<'EOF'
import re,sys
s=open(sys.argv[1]).read()
# nur Funktionsdefinitionen auf oberster Ebene
out=[];keep=False
for l in s.split('\n'):
    if re.match(r'^[a-z_][a-zA-Z0-9_]*\(\) *\{',l): keep=True
    if keep: out.append(l)
    if keep and (l=='}' or re.match(r'^[a-z_]\w*\(\) *\{.*\}$',l)): keep=False
open('/f.sh','w').write('\n'.join(out)+'\n')
EOF
for g in mit ohne ohne-paket; do
  P=$PATH; [ $g = mit ] || P=/b
  rm -f /b/git
  G=$g PATH=$P /b/bash -c '
set -uo pipefail; . /f.sh; SCRIPT_DIR=/r; LANCACHE_ARCHIVE_REF=v9.8.7
lancache_sot_value(){ :; }; is_release_tag(){ [[ "$1" == v[0-9]* ]]; }
print_marked(){ printf "%s\n" "$*"; }; print_error(){ printf "FEHLER %s\n" "$*" >&2; }; print_warn(){ printf "WARN %s\n" "$*" >&2; }
install_packages(){ echo "Paketinstallation: $*"; [ "$G" = ohne ] && ln -s /usr/bin/git /b/git; [ "$G" = ohne ]; }
o=$(lancache_release_archive_tag_or_empty 2>/e); echo "$G rc=$? tag=[$o]"; sed "s/^/    /" /e | head -6'
done
