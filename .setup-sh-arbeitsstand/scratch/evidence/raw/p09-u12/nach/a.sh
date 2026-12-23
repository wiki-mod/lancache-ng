. /p/lib.sh; mkdir -p /q
werte() { f 'e='"$D"'/.env; for k in $(env_file_keys $e); do echo "$k=$(get_env_var $k $e last only)"; done | sort'; }
echo "=== J-48: mehrzeiliger Wert, Abbruch in set_compose_profiles"
for F in alt vorfb neu; do for w in 'CACHEHAMSTER_URLS="a\nb"' 'CACHEHAMSTER_URLS="a\nFREMD=c"' 'CACHEHAMSTER_URLS=a'; do lab_new $F
 { env_std; printf 'SSL_ENABLED=0\n'"$w"'\nEIGENER=alt\n'; } | grep -v ^HTTPS_ENABLED > $D/.env; cp $D/.env /w/vor; werte > /w/a
 f 'set_compose_profiles() { sed -i s/^EIGENER=alt/EIGENER=neu/ '$D'/.env; die "Probe-Abbruch"; }; migrate_env_for_update '$D' 1' > /w/m.txt; echo "-- $F [$w] rc=$?"; grep -E 'Restored|Put the|Could not' /w/m.txt | sed 's/^/  /'
 werte > /w/b; diff /w/a /w/b > /w/d && echo "   Werte gleich" || grep '^[-+][A-Za-z]' /w/d | sed 's/^/   /'; cmp -s $D/.env /w/vor && echo "   Datei byte-gleich"; ls -A $D | grep before; ls -l $D/.env | cut -c1-10; done; done
