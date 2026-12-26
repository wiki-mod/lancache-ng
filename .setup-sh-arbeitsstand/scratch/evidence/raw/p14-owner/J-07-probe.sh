# Probe J-07: Owner aus Basis und neuem Stand, gleiche Eingaben
for t in alt neu; do
  eval "$(sed -n '/^uint_in_range()/,/^}/p;/^cache_size_gb_from_env()/,/^}/p' /$t.sh)"
  for v in 50 50g 50G 08g 51200m 51200M 52428800k 500m 0 0g 1t 50.5g '' abc 5gg; do
    if o=$(cache_size_gb_from_env "$v"); then echo "$t '$v' -> $o"; else echo "$t '$v' -> rc $?"; fi
  done
done
