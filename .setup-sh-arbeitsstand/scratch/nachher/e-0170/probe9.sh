#!/bin/bash
# F1: Einstellungsdatei zum Schreiben; acht Fälle, echtes Schloss, stdout und stderr getrennt
awk '/^setup_command=/{exit} {print}' "$1" > /tmp/kopf.sh; set --; source /tmp/kopf.sh
LANCACHE_SOT_TEXT=$(cat /w/.github/yaml/build-manifest.yml)
PROD_STACK_REL=deploy/prod; DEFAULT_INSTALL_DIR=/nix
git config --global --add safe.directory '*'
hole() { if declare -F writable_env_file > /dev/null; then f=$(writable_env_file "$1") || exit $?; else rename_lone_env_local "$1"; f=$(runtime_env_file_for_install_dir "$1") || exit $?; fi; echo "Datei <$f>"; }
for t in nogit git; do for c in none env local both; do
  r=/t/$c-$t; d=$r/deploy/prod; mkdir -p "$d"
  if [[ $t = git ]]; then git -C "$r" init -q 2>/dev/null; echo T=1 > "$d/.env"; git -C "$r" add -A; git -C "$r" -c user.name=x -c user.email=x@x commit -qm x; rm "$d/.env"; fi
  case $c in env|both) echo A=1 > "$d/.env";; esac; case $c in local|both) echo B=1 > "$d/.env.local";; esac
  echo "== $c $t"; ( hole "$d" ); echo "rc $?"; for x in "$d"/.env*; do [[ $x = *.lock || ! -e $x ]] || echo "${x##*/}: $(cat "$x")"; done
done; done
echo "== Umbenennen scheitert"; d=/t/ro/deploy/prod; mkdir -p "$d"; echo B=1 > "$d/.env.local"; mv() { return 7; }; ( hole "$d" ); echo "rc $?"
