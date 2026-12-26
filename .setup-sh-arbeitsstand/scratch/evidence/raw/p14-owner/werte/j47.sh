mkdir -p /w; source /q/lib.sh; source /q/upshim.sh
echo "##### Update"
for c in '192.0.2.9||' '|boot.0|' '||boot.efi' '192.0.2.9|boot.0|' '192.0.2.9|boot.0|boot.efi' '||'; do IFS='|' read -r s b u <<< "$c"
base "DHCP_MODE=dnsmasq-proxy\nDHCP_PROXY_PXE_BOOT_SERVER=$s\nDHCP_PROXY_PXE_BOOT_FILENAME_BIOS=$b\nDHCP_PROXY_PXE_BOOT_FILENAME_UEFI=$u\n"; mig
echo "--- Server '$s' BIOS '$b' UEFI '$u': rc=$rc $(grep ✗ /w/o2)"; cmp -s /w/vor $STACK/.env && echo "    .env unverändert" || echo "    .env migriert: $(key 'DHCP_PROXY_PXE[A-Z_]*')"; done
echo "##### Install (Fragenblock)"
{ echo 'source /q/lib.sh; set -e; boot_filename_error=x; DHCP_PROXY_PXE_BOOT_SERVER="" DHCP_PROXY_PXE_BOOT_FILENAME_BIOS="" DHCP_PROXY_PXE_BOOT_FILENAME_UEFI=""'; awk '/^    if confirm "Configure PXE boot-pointer support now/{p=1} p{print} p&&/^    fi$/{exit}' /p/repo/setup.sh; echo 'echo "WEITER server=$DHCP_PROXY_PXE_BOOT_SERVER bios=$DHCP_PROXY_PXE_BOOT_FILENAME_BIOS uefi=$DHCP_PROXY_PXE_BOOT_FILENAME_UEFI"'; } > /w/i.sh
i() { echo "--- $1"; (sleep 0.7; IFS='|'; for l in $2; do printf '%s\n' "$l"; sleep 0.5; done) | timeout 15 script -qec "bash /w/i.sh" /dev/null 2>&1 | strip | grep -E '✗|✓|⚠|WEITER'; echo "rc=${PIPESTATUS[1]}"; }
i "Server ohne Dateiname" "y|192.0.2.9|||"; i "Server mit BIOS-Datei" "y|192.0.2.9|boot.0||"; i "leerer Server (bewusst übersprungen)" "y|||"; i "Frage verneint" "n|"
