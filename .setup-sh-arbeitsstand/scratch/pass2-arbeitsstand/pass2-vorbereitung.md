# Pass 2 – lesende Vorbereitung (Arbeitsstand, nicht Evidence)
Stand: inventory.tsv sha256 1da3a772…, baseline blob 42d75578…, 2026-12-05 ~07:30 CET.

Schritt (1) indirekte Referenzklassen, erste Zählung aus der Spalte calls:
- `?expr` (dynamischer Aufruf): 16 Stellen in 13 Funktionen -> pass2-dyn.tsv
  ask_checked(2), _list_answer_ok, install_packages, poll_until, secret_generator_output,
  with_env_lock(2), write_file_atomically, _tar_through, apply_stack_update_ordered,
  stack_update_step, exec_setup_sh, cmd_openrc_loop(2), logbundle_capture.
  Kandidatenmenge je Stelle = Argumente an den Aufrufstellen des Wrappers -> pass2-wrapper.tsv
  (calls-Einträge vs. grep -w-Zeilen; Differenz = Definition + Nicht-Aufrufe, je Symbol prüfen).
- `&name@zeile` (Funktionsname als Datum): 78 Einträge, Schwerpunkt I-0450 (21), I-0438 (6), I-0341 (5) -> pass2-amp.tsv
  Stichprobe: I-0450 (Install: DHCP), I-0438 cmd_secondary, I-0056 prompt_dns_upstream = Prüffunktionen als Argument
  für ask_checked/ask_list (is_valid_*, *_problem); I-0393 = stack_compose/logbundle_cleanup als Argument von
  logbundle_capture bzw. trap. Kandidatenmenge von ?check@283/302 = Vereinigung dieser &-Einträge.
- Dispatcher: 16 cmd_*-Funktionen; Aufruf statisch im case des Hauptteils (Zeilen 10401–10443),
  kein cmd_$x-Muster in der Baseline (grep 'cmd_\$|"cmd_|cmd_\${' leer) -> direkte Aufrufe, keine indirekte Klasse.
  Weitere Fundstellen je cmd_* (z. B. cmd_compose 2604/7986/8317, cmd_backup 3162/6170/7877) in Schritt (3) prüfen.
- trap: 20 Zeilen; Handler-Namen resume_lancache_convergence_after_failed_update, resume_convergence_for_command,
  migrate_env_restore, backup_cleanup, restore_cleanup, rollback_update_after_env_failure; String-Handler 4029, 8108.
  Abgleich mit &name@-Einträgen: alle 8 Handler-Stellen (4401, 4472, 5385, 6224, 6359, 7841, 7900, 7907) je genau 1 Eintrag.
- declare -f: nur 11165 (validate_initial_env liest den Rumpf von render_initial_env als Text, kein Aufruf); export -f/typeset -f: keine.
- setup.sh-Selbstaufrufe (= Aufrufer des Dispatchers): Kandidaten aus grep 'setup\.sh …|SCRIPT_DIR/setup\.sh':
  3336 (setup_sh in OpenRC-Init-Erzeugung), 3392/3402 (systemd-Units rufen compose über setup.sh),
  7729–7743 exec_setup_sh, 8118/8120 (?$SCRIPT_DIR/setup.sh in cmd_openrc_loop); übrige Treffer sind Meldungstexte.
  Vollständig erst mit AST-Abfrage (Befehlswort oder Heredoc-Inhalt mit setup.sh), nicht per grep.
  AST-Abfrage über den Wort-Owner (worttext_jq, Befehlskopf nicht literal oder mit „setup“; pass2-dyn-koepfe.tsv):
  15 dynamische Köpfe = die 16 ?expr-Stellen des Inventars ohne 7739; 7739 ist `exec "$script"` (Kopf exec, Ziel Arg 1),
  im Inventar richtig als ?script erfasst. Übrige AST-Treffer sind literale Funktionsnamen (exec_setup_sh,
  resolve_setup_bootstrap_ref). -> Klasse „Selbstaufruf“ = 7739 (andere Fassung), 8118/8120 (eigene), Host-Units.
  Gelesen (3335–3462, 8100–8125): Host-Units/Init-Skripte rufen zur Laufzeit `$SCRIPT_DIR/setup.sh` mit
  `compose <stack_dir> up -d|down` (OpenRC start/stop, systemd ExecStart/ExecStop), `openrc-loop converge|auto-update <stack_dir>`
  (OpenRC command_args), `converge-tick <stack_dir>` und `auto-update <stack_dir>` (systemd ExecStart);
  cmd_openrc_loop ruft converge-tick bzw. auto-update. -> Aufrufer von cmd_compose, cmd_openrc_loop, cmd_converge_tick,
  cmd_auto_update sind auch installierte Host-Units (externer Vertrag: Unterbefehl + Argumentform müssen über Updates stabil bleiben).
Schritt (2) externe Konsumenten: git grep auf origin/current_dev, rust_mono_api ausgenommen.
- origin/current_dev 37921576: setup.sh-Blob = 42d75578 (Baseline unverändert).
- `git grep -l -w setup.sh`: 22 Dateien (pass2-extern-dateien.txt): 8 Wurzel, 7 docs, 4 .github, 2 services, 1 deploy.
- Vertragsstellen (Kandidaten, je Treffer in Pass 2 einzeln lesen):
  ci.sh 13536–13560 (CI ruft setup.sh-Befehle auf einer Einmal-.env, Lock setup-run.lock), 13678/13692 (.env);
  ci.bats 491–503 (Rollback, LANCACHE_STATE_DIR), 736–747/860/922–929 (Rollback, kea-Snapshot), 1629–1638 (LANCACHE_REPO_URL = SOT);
  build-manifest.yml 274–891 (gemeinsame Werte setup.sh/Compose/ui, Unit-Timings);
  lancache-ng.rs 3639–3666 (gleiche flock-Datei, validate_env_value-Regel), 6920/8040 (secondary-Registrierung), 7504 (reset-config-Form);
  domains.html 467 (`./setup.sh secondary --rotate`); .gitattributes 17 (export-subst); .gitignore 27/58.
Schritt (3) callers invertieren + grep-Gegencheck je Symbol.
- Rohumkehr (pass2-callers-roh.tsv): 423 FUNC, 2665 Referenzen (name@ und &name@, ?expr ausgenommen).
- Ohne jede Referenz: nur is_valid_ipv6 (I-0043, 464–467). Zugeschnittene Suche: Wort nur an der Definition;
  kein dynamischer Name (is_valid_$…, "is_…"), kein eval/compgen/declare -F, declare -f nur render_initial_env;
  kein source/. von setup.sh im Repo (origin/current_dev, rust_mono_api ausgenommen). -> Kandidat „ohne Aufrufer“,
  Disposition in Pass 2 (Owner ip_value_form bleibt).
- grep-Gegencheck (grep -nowF über alle 423 Namen, 3150 Name/Zeile-Paare): nach Abzug der Referenzzeilen und
  Definitionsköpfe 490 Paare, davon Kommentare weg -> 428: 410 `name() {` (line_from zählt den Kommentarkopf),
  8 `name() (` (Subshell-Rumpf), 9 Meldungs-/Hilfetexte (ask 248/249/6503/6598/6714, ask_list 324, confirm 6673,
  managed_secret_env_keys 2065, render_initial_env 11166) und 2604 `grep -q '^cmd_compose()' "$STACK_SETUP_SH"`
  (liest eine ANDERE setup.sh-Fassung als Text -> Versionsvertrag, 12-compatibility). Gegenrichtung: 0 Referenzen ohne
  grep-Treffer in ihrer Zeile.

Prüfpunkt (4) CI-Verwebung (Maintainer 2026-12-05 07:31 CET), erster Lesedurchgang nur am aktuellen Code:
- list-prompts: Testmodus im Produktcode. WIZARD_INTROSPECT_MODE an 12 Stellen (195, 239, 665, 867, 10390, 10396,
  10460, 10511, 10587, 10619, 10940, 10981, 11314), Antwortdatei fd 9 (10396), Recorder wizard_introspect_record_prompt
  (210–226); im Modus werden root-, Docker- und git-Prüfungen und das Anlegen der Datenordner übersprungen.
  Kommentar 10458: „lets list-prompts run cheaply in CI“. Aufrufer auf origin/current_dev: kein Skript unter .github;
  docs/combined-release-and-checklist.md 10.1 Schritt 2–3 (Release-Checkliste: Promptfolge ableiten, per expect in
  `setup.sh install` einspeisen). -> Einordnung (Testhaken/CI-Rest vs. gewollter Vertrag) ist Maintainer-Entscheidung
  nach Pass 2; dafür Verhalten je Zweig erfassen.
  Verhalten je Zweig (gelesen gegen 07:47 CET): ask (239) schreibt `PROMPT<TAB>Frage<TAB>Vorgabe` statt vom Terminal zu lesen,
  Antwort aus fd 9 oder Vorgabe; 665 keine DNS-Abfrage; 867 kein `ip addr add`; 10940 kein Passwort erzeugt;
  10460/10511/10587/10619 root-, Voraussetzungs-, git- und Ordnerschritte übersprungen; ab 10981 alle Host-Änderungen
  übersprungen; 11314 Ende vor Image-Pull und Host-Diensten. = Trockenlauf der Installationsfragen. In der Hilfe (6501)
  für Kunden sichtbar; Nutzer laut Repo nur die Release-Checkliste (Fragenfolge für expect).
- Richtung CI -> setup.sh (gelesen): ci.sh `_ci_setup_run` (13536–13570) ruft setup.sh als Blackbox in einem eigenen
  Prozess auf, Einmal-.env, Lock `$CI_TMPDIR/setup-run.lock`; „it loads none of it“. Verwendete Unterbefehle:
  `compose <dir> config --environment` (ci.sh 19346) und `reset-to-last-known-good-config <svc> <dir> … --yes`
  (ci.bats 507, LANCACHE_STATE_DIR in der Einmal-.env). -> externer Vertrag. `--yes` ist in setup.sh allgemein für
  „scripted use“ dokumentiert (6802) und auch bei reset-sign-in vorhanden, also kein reiner CI-Haken.
- Frage Maintainer (nach 07:35 CET) „Verhalten, das nicht das Produkt steuert?“ – Kandidatenliste für die capability-Spalte:
  list-prompts-Modus; is_valid_ipv6 (ohne Aufrufer); validate_initial_env (11160ff., liest den eigenen Quelltext von
  render_initial_env per declare -f) -> GELESEN gegen 07:47 CET: Produktverhalten. Prüft vor dem Schreiben der .env jeden
  Wert, den die Vorlage per ${VAR} nutzt, mit validate_env_value (Kundenantworten mit Zeilenumbruch/Anführungszeichen
  würden die .env brechen); der Quelltext wird nur gelesen, um die Variablenliste zu bestimmen. Kein Kandidat mehr; CI-Kommentare 2041/3825/3857/8938.
  Geprüft und Produkt: R:env-Variablen LANCACHE_UPDATE_*/LANCACHE_BACKUP_ROOT (export_update_resume_state 7722ff.,
  Übergabe an den eigenen Neustart), LOCK_REPO/LANCACHE_CHANNEL_PINS (pin_channel_stack, intern),
  LANCACHE_SETUP_GIT_REF (dokumentierte Nutzeroption 6566ff.); keine davon wird unter .github gesetzt.
- (erledigt, Ergebnis unter „CI-Kommentar-Stellen“) weitere Kandidaten: Werte/Formate, die nur ci.sh braucht (z. B. Kommentare „ci.sh bakes the same rows“
  3825, „compose and ci.sh get resolved paths“ 3857, „setup.sh and ci.sh judge Kea replies“ 8938) – dort prüfen, ob
  setup.sh-Verhalten nur für ci.sh existiert oder ob es ein gemeinsamer SOT-Owner ist (AG-CODE-011, gewollt).

Negativkontrolle parallel – Engpass im Entwurf (gegen 07:47 CET beobachtet): nur_blob/n12b warten synchron auf den Job ihres
Falls; währenddessen startet die Hauptschleife keine neuen Fälle. Nächste Fassung: run_job legt am Ende eine Fertig-Marke
an, die abhängige Prüfung läuft selbst als Hintergrundjob in eigenem Slot und wartet auf die Marke.

CI-Kommentar-Stellen (gelesen 07:48 CET): runtime_defaults_expand (3827, Aufrufer I-0206@3821), sot_compose_env (3859,
I-0159@2618), kea_reply_check (8939, I-0402@8933), secret_generator_output (2044, I-0126@2074/2081, I-0200@3734):
alle von setup.sh selbst aufgerufen = Produktverhalten; der Kommentar sagt nur, dass ci.sh dieselben SOT-Zeilen
unabhängig auswertet (ci.sh lädt setup.sh nicht). Kein CI-Rest in setup.sh; eine mögliche Doppelung liegt in ci.sh
(außerhalb dieses Auftrags, nur als Hinweis an den Maintainer).
Stand Prüfpunkt (4): offen bleibt nur list-prompts (Trockenlauf, in der Kundenhilfe sichtbar, Nutzer nur Release-Checkliste).

Schritt (2) Doku-Versprechen (git grep -oE 'setup\.sh( +(--?[a-z-]+|[a-z][a-z-]+))+' auf README.md, docs, CONTRIBUTING,
SECURITY, CHANGELOG, services/ui, deploy; 07:49 CET): update 31, compose 22, install 16, secondary 12,
reset-to-last-known-good-config 12, restore 5, reset-sign-in 5, backup 5, configure-upstream-dns 3, update-ip 2,
create-logs-for-issue 2, auto-update 2, list-prompts 1, debug 1, --reconfigure 1, --help 1; „wireguard“ 1 = nur
Planungsdokument (design-wireguard-remote-access.md, Befehl existiert nicht); übrige Treffer (uses, then, sets, …) Fließtext.
-> alle 16 Kundenbefehle der Hilfe sind in der Doku zugesagt (12-compatibility: Argumentformen je Fundstelle lesen).
- Doku-Aufrufe mit Argumenten: pass2-doku-aufrufe.txt (130 Fundstellen, Datei:Zeile:Form), u. a. compose deploy/prod|/opt/lancache-ng <compose-args>, secondary --rotate|--name, update [install-dir].

Erreichbarkeit je Befehl (07:50 CET): Graph aus calls (name@ und &name@, ?expr ohne Kante), Ziele FUNC+NFUNC (1678 Kanten);
Startpunkte: 16 cmd_* plus install = TOP I-0443, I-0445..I-0459 (I-0454/I-0455 sind FUNC render_initial_env/validate_initial_env, über I-0456 erreicht), plus Dispatcher I-0444.
Statisch, alle Zweige = Über-Approximation. pass2-erreichbarkeit.tsv (Funktion -> Befehle), pass2-befehle-uebersicht.txt.
Unerreichbar: nur is_valid_ipv6; print_usage nur über den Dispatcher (Hilfe). list-prompts ist kein eigener Startpunkt (Install-Pfad im Trockenlauf).

Parallele Negativkontrolle Probe 1 (negcontrol-parallel.sh, JOBS=6, Prüfstand = ce28099 für evidence/inventory/baseline): 2026-12-05 07:33:24–07:56:08 CET, rc 0, wall 1364 s, maxrss 363 MB; 108 Zeilen, 106 WIE-ERWARTET, 1 GRENZE, 0 ABWEICHUNG, 0 Endleerraum; erste 55 Zeilen byte-gleich zur laufenden Referenz (Vollvergleich nach deren Ende). Lief neben der Referenz (Konkurrenz um CPU).
Probe 2 (negcontrol-parallel2.sh, ohne Engpass) gestartet 07:56:27 CET; Erwartung: byte-gleich zu Probe 1 und zur Referenz.
Probe 2 (negcontrol-parallel2.sh, JOBS=6, danach/Fertig-Marken): 07:56:21–08:17:41 CET, rc 0, wall 1280 s, maxrss 372 MB; byte-gleich zu Probe 1; erste 73 Zeilen byte-gleich zur Referenz. Kaum schneller als Probe 1 -> Engpass nicht Hauptursache; Durchsatz-begrenzt (Arbeitsdateien 2,7 GB je Volllauf).
Laufzeit je Skript (ab Fallanlage, inkl. Warten auf Platz): p1check 52× Mittel 85 s, cmpclosure 28× 85 s, e0047-belege 7× 205 s (max 388 s), cmpstate 5× 64 s, cmpcalls 7× 44 s, cmpeffects 3× 62 s.
Probe 3 (JOBS=10) gestartet 08:18:37 CET: prüft Nutzen und JOBS-Unabhängigkeit der Ausgabe.
Probe 3 (JOBS=10): 08:18:33–08:33:56 CET, rc 0, wall 924 s, maxrss 373 MB; byte-gleich zu Probe 2 (JOBS=6) -> Ausgabe unabhängig von JOBS belegt. Vorschlag: Fassung 2 mit JOBS=10 nach dem Commit der Referenz als eigener Schritt (R15-3) übernehmen; Abnahme = byte-gleich zur vollständigen Referenz.
