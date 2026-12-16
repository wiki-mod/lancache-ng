# Probe C027 (E-0101 s3c): I-0143 migrate_proxy_security_mode_for_update unverändert aus kopf.sh (= head -n 10358 baseline).
# debian:trixie, --network none, set -euo pipefail aus setup.sh Zeile 18. Nur die Funktion, kein ganzer update-Lauf.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
cmp <(head -n 10358 "$W/setup.sh") "$W/kopf.sh" && echo "kopf.sh = head -n 10358 baseline"
cmp "$W/setup.sh" <(git -C /opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here show 37921576e8fef2ac73365dc2116e254d421c20f8:setup.sh) && echo "baseline = R:setup.sh"
docker run --rm --network none -v "$W:/r:ro" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
echo "Optionen: $-  pipefail=$(set -o | awk "/pipefail/{print \$2}")"
echo "SOT-Default PROXY_SECURITY_MODE=[$(prod_env_default PROXY_SECURITY_MODE)]"
echo "SOT-Default PROXY_ALLOWED_CLIENT_CIDRS=[$(prod_env_default PROXY_ALLOWED_CLIENT_CIDRS)]"
f=/opt/t/deploy/prod/.env
mk() { rm -rf /opt/t; mkdir -p /opt/t/deploy/prod; printf "%s\n" "$@" > "$f"; }
lauf() { echo "  vorher:"; sed "s/^/    /" "$f"; ( migrate_proxy_security_mode_for_update "$f" ); echo "  [rc=$?]"; echo "  nachher:"; sed "s/^/    /" "$f"; }
echo; echo "=== P1 strict, CIDRs leer (README-Vorlage)"; mk PROXY_SECURITY_MODE=strict PROXY_ALLOWED_CLIENT_CIDRS=; lauf
echo; echo "=== P2 strict, CIDRs fehlen"; mk PROXY_SECURITY_MODE=strict; lauf
echo; echo "=== P3 strict, CIDRs gesetzt"; mk PROXY_SECURITY_MODE=strict "PROXY_ALLOWED_CLIENT_CIDRS=192.0.2.0/24"; lauf
echo; echo "=== P4 lazy, CIDRs leer"; mk PROXY_SECURITY_MODE=lazy PROXY_ALLOWED_CLIENT_CIDRS=; lauf
echo; echo "=== P5 zweiter Lauf nach P1 (Idempotenz)"; mk PROXY_SECURITY_MODE=strict PROXY_ALLOWED_CLIENT_CIDRS=; ( migrate_proxy_security_mode_for_update "$f" ) >/dev/null; lauf
' 2>&1
