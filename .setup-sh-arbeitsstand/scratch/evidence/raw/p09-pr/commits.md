**Überholt (E-0160 §3):** Der PR-Zweig hat drei Commits statt eines je Abschnitt: 28af3b1a, 438fc2bc, 5f4af2bc.

# Entwurf der Commit-Nachrichten für den PR-Zweig (cld/setup-sh-pr)

Noch nicht committet. Je Abschnitt ein Commit, Baum aus `baeume.txt`. Titel beim Commit mit `CLD-$(date +%s) `.
Vor dem Commit je Abschnitt ergänzen: Überlegung, Suche davor, Owner, Suche danach aus `nachweise.json`; die Zeile „Evidence gap“ nach der
Antwort auf F-022; die AG-CODE-011-Bestätigung nur, wo sie dann wahr ist. Owner-Namen gegen den Baum des Abschnitts prüfen, nicht gegen den Endstand.

## U-02
setup.sh: one env reader after the compose grammar, writers under one lock
- env files are read as compose reads them: process, .env.local, .env (J-01, J-41)
- a writer reads only the file it changes and refuses a key that .env.local sets (J-02, J-03)
- check and write happen under one lock; an operation lock keeps two runs apart (J-32)

## U-01
setup.sh: one bool reader, colour per output, skip notice
- stored yes/no keys accept the words of the schema; another word stops and names the key (J-37)
- a redirected stderr gets no colour codes (BF-017)
- a cache volume left out of a config backup is a skip, not a warning (J-45)

## U-04
setup.sh: check platform, root, role and tools before any change
- the platform check reads the build matrix of the SOT (J-09)
- Buildx is checked whenever Docker exists and installed per package manager (J-42)
- one table names the commands that need root; one check keeps primary commands off a secondary (J-35)
- help needs neither root nor a download; curl is installed before the first download (J-52)
Not included: J-08 (script and SOT from one ref).

## U-05
setup.sh: code and images must fit, local work is kept
- an update keeps local commits of a channel branch (J-11)
- a fixed image tag is checked where the code ref is chosen (J-31)
- a channel and a tag that contradict each other stop before a change (J-10)
- install uses the local source instead of a second clone (J-54)
- second checks print the message of their owner (J-20)

## U-06
setup.sh: role check before any change, current turns before the start
- a primary install stops on a host that runs a secondary, and the other way round (A-1, C-1 a)
- a channel switch turns current right before the start (A-2)
- <state root>/setup.sh links to current/setup.sh (A-3)
- compose gets the real path; only a usable checkout counts as a source (J-12, J-13)

## U-07
setup.sh: one exit frame, one lifecycle of the host services
- a signal is an abort; every command cleans up in one frame (J-14)
- one lock for all runs that start the stack (J-32, J-39)
- units survive a Docker stop and paths with blanks (J-39)
- host services start only after a healthy start; an unhealthy start is an error (C-6 a, A-8)

## U-08
setup.sh: one address rule, all ports checked before a change
- the HTTPS bind of a secondary comes from the compose default (J-15)
- one IPv4 rule for every path (J-16)
- all published ports are read from compose and checked first (J-36)
- arping checks that no other device holds an address (C-7 a)

## U-09
setup.sh: DNS and DHCP settings follow the services
- forward zones follow the rule of the dns service (J-17)
- an update keeps PROXY_SECURITY_MODE=strict (J-18)
- an IPv6 Kea address gets brackets (J-21)
- an incomplete PXE boot pointer stops install and update (J-47)

## U-10
setup.sh: placeholder rule as in Rust, an open Admin UI stays open
- blanks around a placeholder do not hide it (J-23)
- an update keeps an Admin UI that was set to run without sign-in (J-43)

## U-11
setup.sh: restore checks the backup first and keeps its rights
- one unpack form keeps rights (J-25); the rollback sets current through its one setter (J-26)
- one owner copies a file under a new name (J-38, C-5 a)
- restore checks the backup before it stops the stack (J-40)

## U-12
setup.sh: migration writes only what differs and puts back only what it changed
- default values stay out of .env (J-05, J-06); derived and dead keys are not written (J-30)
- .env.local is never written and renamed only by commands that write settings (J-27, J-29)
- a set PDNS_DIR stays (J-28); one test finds old data (J-49); an old config file is taken only when valid (J-50)
- a failed migration puts back only its keys (J-48); a cache size that is no whole GiB is named (A-7)
The old DHCP/DNS pair stays as it is (C-4 b).

## J-33
setup.sh: an install over an install keeps a copy and pauses first
- lock and pause start before the first file; an abort puts the previous settings back (J-33)
- bind addresses are checked without a terminal (A-9)
- a restore prints the messages of its test run only when it fails

## C-3
setup.sh: an update tries the new code beside the running one
Settings copy, compose check and image pull run in <checkout>.new. Up to the new start every failure rolls back (C-3).

## C-2
setup.sh: keep the settings of a secondary in <state root>/secondary
A channel switch swaps only code. secondary --rotate moves the old settings; the next run removes the old copies (C-2).

## SC2250
setup.sh: braces around every variable
Applied from ShellCheck's own fixes; nothing but braces changed. Not a change of any capability.

## C-9
docs: audit policy for setup.sh
Neue Datei, freigegeben als C-9 a (AG-CODE-013). Bestätigung und Suche stehen im Commit 959f2513 und werden übernommen.

## J-44
setup.sh: explicit error handling without set -e, one owner per helper
Umfasst 038e31dd, c35fe41a, 78b15187, ff181652, ec4150e6, 6811fa73 und die Dokumentation. Nicht sauber trennbar, deshalb Punkte einzeln nennen:
- set -e is gone; each failure is handled where it happens (J-44)
- a backup includes a repo path that compose names through ${SOT_<KEY>} (BF-035)
- the settings copy of the update try-out leaves out the template .env (kleine sichtbare Änderung, nicht „unchanged“)
- a failed operation lock stops the run
- one owner per helper: Liste aus E-0155 §3
- several keys of one change are written under one lock; image pins are read by the env parser (J-32, J-01)
- the syslog directory of an install follows .env.local as compose does (J-41)
- a git, realpath, dirname or basename error is no longer read as "no" or as an empty path (J-44, E-0155 §6): yes_no_or_die, git_ref_exists, channel_ref_commit, is_channel_layout_repo, channel_images_commit, own_secondary_dir

## F-021
Je freigegebenem Punkt ein eigener Commit mit Überlegung, Suche davor, Probe und Suche danach.
