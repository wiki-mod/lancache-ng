# shellcheck shell=bash
# Schritt-Helfer der eval-Treiber (.arbeit/eingaben-e0050.sh, evidence/raw/e0050e-buildtools-lauf.sh,
# evidence/raw/e0050h-tar-probe.sh), per source geladen.
# schritt [-r "<erlaubte rc>"] <befehlstext>: gibt "$ <text>" aus, fuehrt den Text per eval aus und gibt "rc <n>" aus.
# Ein rc ausserhalb der erlaubten Menge (Vorgabe "0") wird mit FEHLER markiert und setzt fehl=1; ein erlaubter rc ungleich 0
# wird mit "(erlaubt: ...)" markiert. -r "0 1" nur an einem einzelnen Befehl, wo 1 ein Ergebnis ist (grep: kein Treffer;
# git diff --quiet und diff: Unterschied), nicht an einer Pipe: dort meldet pipefail den rc des rechtesten
# fehlgeschlagenen Glieds, und ein Filter mit rc 1 bei Fehler (uniq, paste, wc, tee) waere nicht zu unterscheiden.
# Ein Befehlstext aus mehreren Befehlen muss jeden Fehler in seinen rc fuehren (&&, || exit), sonst geht er verloren.
# Der Aufrufer setzt pipefail (sonst zaehlt bei a | b nur b) und endet mit schritt_ende. Scheitert die Ausgabe des
# Helfers selbst, setzt das ebenfalls fehl=1.
fehl=0
schritt() {
  local schritt_erlaubt=0 schritt_rc
  if [[ "${1}" == -r ]]; then
    schritt_erlaubt=${2:?erlaubte rc fehlen}
    shift 2
  fi
  printf '\n$ %s\n' "$*" || fehl=1
  eval "$*"
  schritt_rc=$?
  case " ${schritt_erlaubt} " in
    *" ${schritt_rc} "*)
      if [[ ${schritt_rc} -eq 0 ]]; then
        printf 'rc %s\n' "${schritt_rc}" || fehl=1
      else
        printf 'rc %s (erlaubt: %s)\n' "${schritt_rc}" "${schritt_erlaubt}" || fehl=1
      fi
      ;;
    *)
      fehl=1
      printf 'rc %s FEHLER (erlaubt: %s)\n' "${schritt_rc}" "${schritt_erlaubt}"
      ;;
  esac
}
# schritt_ende: gibt "fehl <n>" aus und beendet den Treiber mit rc <n> (0: alle Schritte im erlaubten Bereich).
schritt_ende() {
  printf '\nfehl %s\n' "${fehl}" || fehl=1
  exit "${fehl}"
}
