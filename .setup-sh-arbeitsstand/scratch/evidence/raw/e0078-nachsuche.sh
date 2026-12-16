# Nachsuche C004 (Gegenprüfung Punkte 5 und 6); Baseline, Kommentare eingeschlossen, damit Absichtserklärungen sichtbar sind
s() { printf '\n$ %s\n' "$1"; bash -c "$1"; printf '[rc=%s]\n' "$?"; }
B=baseline/setup.sh; export B
# Punkt 6: aktueller Branch / HEAD in anderen Darstellungsformen
s 'grep -n -- "symbolic-ref\|branch --show-current\|rev-parse --abbrev-ref\|\.git/HEAD\|git branch\b" "$B"'
s 'grep -n -- "rev-parse HEAD\|rev-parse --verify HEAD\|HEAD\^{commit}\|log -1 --format=%H\|rev-parse --short" "$B"'
# Punkt 6: Repository-Inhalt zu einer Ref holen
s 'grep -n -- "git clone\|curl -fsSL\|codeload\|/archive/\|tar.gz\|git archive" "$B"'
s 'grep -n "load_script_dir_sot$\|^install_missing_tools git\|install_missing_tools git" "$B"'
# Punkt 5: Zustände und native Mittel aus dem Reasoning
s 'grep -n -- "@{u}\|@{upstream}\|--single-branch\|clone --branch\|--depth" "$B"'
s 'grep -n -i -- "force-push\|force push\|forced update\|non-fast-forward\|--force\b" "$B"'
s 'grep -n -i -- "untracked\|ls-files --others\|--others\|stash" "$B"'
s 'grep -n -- "fetch --prune --tags origin\|ls-remote origin\|Failed to refresh repository" "$B"'
