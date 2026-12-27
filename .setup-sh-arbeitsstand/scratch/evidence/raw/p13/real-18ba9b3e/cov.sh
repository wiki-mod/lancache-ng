mkdir -p /cov; mkfifo /cov/p; exec 7<>/cov/p
awk 'match($0,/^\++F:[A-Za-z_0-9]+:/){n=substr($0,1,RLENGTH); sub(/^\++F:/,"",n); sub(/:$/,"",n); if(!s[n]++){print n >> "/cov/f"; fflush("/cov/f")}}' <&7
