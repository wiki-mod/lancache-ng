# alt/neu: jeder flache SOT-Schlüssel, release-Zeilen, Zeichenregel, Digest, Listen
lade(){ awk '/^[a-z_0-9]+\(\) ?[{(]/{p=1;b=c} /^#/{c=c $0 "\n"} !/^#/{if(!p)c=""} p{print} /^[})]/{if(p){p=0;c=""}}' "$1"; grep -aE '^(readonly )?(ENV_UNSAFE|ORIGIN_BRANCHES|APT_|DOCKER_|PACMAN_|APK_)' "$1"; }
lauf(){ ( source <(lade /r/$1.sh); set +e; die(){ echo "DIE $*" >&2; exit 1; }
 LANCACHE_SOT=/r/m.yml; LANCACHE_SOT_TEXT=$(cat /r/m.yml)
 for b in runtime release; do
  for k in $(awk -v b="$b:" '$0==b{f=1;next} f&&/^[^ #]/{exit} f&&/^  [a-zA-Z_0-9]+:/{sub(/:.*/,"");print $1}' /r/m.yml); do
   for a in value list; do echo "== $b $k $a"; ( lancache_sot_read $a $k $b ) 2>&1; done; done; done
 for k in channel release ref source former retired; do echo "== rows $k"; ( lancache_release_rows $k ) 2>&1; done
 echo "== keys"; prod_state_keys; managed_secret_env_keys
 for v in a 'a b' 'a$' 'a`' 'a"' "a'" 'a\' 'a#' $'a\nb' '' 'a]' 'a^' 'a-' 'ä' 'a!' 'a[b'; do env_value_is_safe "$v"; echo "safe $? $(printf %q "$v")"; done
 for t in latest nightly edge sha-1234567 sha-0123456789012345678901234567890123456789 v1.2.3 v1.2.3-rc.1 v1 ''; do ( validate_lancache_image_tag "$t" ) 2>&1; echo "tag $? $t"; done
 for x in ghcr.io 'g/h' 'localhost:5000' ''; do ( LANCACHE_IMAGE_REGISTRY=$x resolve_lancache_image_registry "" ) 2>&1; echo "reg $?"; done
 ); }
lauf alt > /tmp/a 2>&1; lauf neu > /tmp/n 2>&1; wc -l /tmp/a /tmp/n; diff /tmp/a /tmp/n && echo GLEICH
