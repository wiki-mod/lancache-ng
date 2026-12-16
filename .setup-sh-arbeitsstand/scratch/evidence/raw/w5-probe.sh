p='printf "src=[%s] dir=[%s]\n" "${BASH_SOURCE[0]:-}" "$(cd "$(dirname "${BASH_SOURCE[0]:-}")" && pwd)"; [ -t 0 ] && echo stdin=tty || echo stdin=notty'
mkdir -p /w/a && cd /w/a && printf '%s\n' "$p" > /w/s.sh
echo "1 lokal:";      bash /w/s.sh install
echo "2 pipe:";       cat /w/s.sh | bash -s -- install
echo "3 procsubst:";  bash <(cat /w/s.sh) secondary
echo "4 pipe ohne Argument:"; cat /w/s.sh | bash
