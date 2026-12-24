## EG-027 (U-05) Nachweis E-0062
Verhalten: nein
Owner: SOT:release.tag_commit,tag_final,tag_prerelease · –
Zu ändernde Stellen (4):
- S1: I-0249 `validate_lancache_image_tag` 4565,4571
- S2: I-0273 `lancache_promote_lock_held` 4934
- S3: I-0275 `lancache_channel_ref_pass` 4975-4976,4987
- S4: I-0281 `channel_stack_commit` 5152
Bleibt (retain): I-0247; I-0248
Abweichungen: I-0249: Grammatik zusätzlich als Fehlertext ('40-hex', 'vX.Y.Z / vX.Y.Z-rc.N') neben der SOT-Regex / I-0275: Fehlerklasse über den Text 'not found' (Werkzeug-/Versionsabhängig; statisch). Hilfetext p / I-0281: jq ohne vorherige Installationsprüfung: fehlt jq, scheitert 'jq -e' (127), revs bleibt lee

## EG-037 (U-05) Nachweis E-0065
Verhalten: J-10
Owner: I-0289 · I-0289 `resolve_lancache_image_tag` 5295–5338
Zu ändernde Stellen (2):
- S1: I-0258 `resolve_lancache_image_channel` 4741–4756
- S2: I-0259 `lancache_channel_of` 4757–4768
Bleibt (retain): I-0287; I-0288; I-0289
Abweichungen: I-0289: Kanal-Auflösung hier (5317-5324) und in I-0258 mit verschiedener Reihenfolge (Duplikat-Hyp

## EG-041 (U-05) Nachweis E-0065
Verhalten: J-20
Owner: I-0081 · I-0081 `is_offered_channel` 1209–1220
Zu ändernde Stellen (3):
- S1: I-0252 `validate_lancache_image_channel` 4620-4625
- S2: I-0438 `cmd_secondary` 9944
- S3: I-0444 `(Dispatcher)` 10381-10382
Bleibt (retain): I-0081; I-0377
Abweichungen: I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0444: Zwei Argumentkonventionen: ein Teil der Befehle erhält nur ${2:-…}, weitere Argumente werd

## EG-043 (U-05) Nachweis E-0066
Verhalten: J-11
Owner: I-0185 · I-0185 `git_tracked_changes` 3481–3488
Zu ändernde Stellen (4):
- S1: I-0186 `require_clean_repo` 3489–3498
- S2: I-0212 `config_prod_edited_files` 3969-3970
- S3: I-0347 `channel_checkout_target` 7438
- S4: I-0357 `remove_root_checkout` 7573-7588
Bleibt (retain): I-0185
Abweichungen: I-0347: Lokale Arbeit wird hier nur als getrackte Änderung erkannt; I-0357 prüft zusätzlich lokale / I-0357: Löscht .env, .env.local und .env.lock des Root-Stacks, ohne selbst zu prüfen, dass sie vor

## EG-071 (U-05) Nachweis E-0074
Verhalten: nein
Owner: SOT:LANCACHE_REPO_URL · –
Zu ändernde Stellen (3):
- S1: I-0006 `LANCACHE_REPO_URL` 52–55
- S2: I-0257 `resolve_lancache_image_prefix` 4737
- S3: I-0426 `lancache_repo_file_text` 9622
Bleibt (retain): –
Abweichungen: I-0257: Fallback aus der Repo-URL mit Literal 'https://github.com/', die Registry dagegen aus SOT  / I-0426: Ohne Ref wird HEAD geladen (nicht gepinnt) (statisch). Kein curl-Timeout (statisch). URL-B

## EG-072 (U-05) Nachweis E-0074
Verhalten: nein
Owner: I-0274 · I-0274 `plain_digest` 4937–4947
Zu ändernde Stellen (1):
- S1: I-0275 `lancache_channel_ref_pass` 4990
Bleibt (retain): I-0274
Abweichungen: I-0275: Fehlerklasse über den Text 'not found' (Werkzeug-/Versionsabhängig; statisch). Hilfetext p

## EG-083 (U-05) Nachweis E-0074
Verhalten: nein
Owner: I-0078 · I-0078 `warn_experimental_channel` 1139–1145
Zu ändernde Stellen (2):
- S1: I-0080 `choose_lancache_channel` 1191
- S2: I-0275 `lancache_channel_ref_pass` 4978
Bleibt (retain): I-0078
Abweichungen: I-0080: Zweite Bestätigung im Preset- und im Prompt-Pfad mit unterschiedlicher Bedingung (Preset z / I-0275: Fehlerklasse über den Text 'not found' (Werkzeug-/Versionsabhängig; statisch). Hilfetext p

## EG-086 (U-05) Nachweis E-0075
Verhalten: nein
Owner: I-0260 · I-0260 `lancache_tag_kind` 4769–4782
Zu ändernde Stellen (4):
- S1: I-0252 `validate_lancache_image_channel` 4618-4619
- S2: I-0282 `lancache_image_refs_for_tag` 5179-5180
- S3: I-0289 `resolve_lancache_image_tag` 5302,5319
- S4: I-0291 `migrate_env_for_update` 5421-5423,5432
Bleibt (retain): I-0251; I-0260
Abweichungen: I-0260: 'fixed' per Glob (sha-*, v[0-9]*), I-0247/I-0248 prüfen dieselbe Frage per SOT-Regex (zwei / I-0282: Frühere Kanalnamen gelten hier nicht als Kanal (nur release-Zeilen 'channel') und würden a / I-0289: Kanal-Auflösung hier (5317-5324) und in I-0258 mit verschiedener Reihenfolge (Duplikat-Hyp / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St

## EG-087 (U-05) Nachweis E-0075
Verhalten: nein
Owner: I-0262 · I-0262 `lancache_channel_source_branches` 4793–4801
Zu ändernde Stellen (5):
- S1: I-0263 `lancache_channel_branches` 4802–4810
- S2: I-0264 `is_channel_branch` 4811–4819
- S3: I-0265 `lancache_channel_branch_words` 4820–4829
- S4: I-0266 `lancache_channel_code_ref` 4845-4846
- S5: I-0280 `pin_channel_stack` 5092-5093
Bleibt (retain): I-0262
Abweichungen: I-0280: Parameterübergabe an I-0273 über dynamisches Scoping von local LOCK_REPO (implizite Kopplu

## EG-088 (U-05) Nachweis E-0075
Verhalten: nein
Owner: SOT:release.install_channel · –
Zu ändernde Stellen (3):
- S1: I-0080 `choose_lancache_channel` 1177,1188,1202
- S2: I-0276 `lancache_channel_image_refs` 5024-5027
- S3: I-0375 `lancache_other_channels` 8192
Bleibt (retain): –
Abweichungen: I-0080: Zweite Bestätigung im Preset- und im Prompt-Pfad mit unterschiedlicher Bedingung (Preset z / I-0276: Eigene Retry-Schleife (Pass 2: weitere Retry-Owner in setup.sh; Duplikat-Hypothese). max/b

## EG-089 (U-05) Nachweis E-0075
Verhalten: nein
Owner: I-0079 · I-0079 `confirm_experimental_channel` 1146–1154
Zu ändernde Stellen (1):
- S1: I-0080 `choose_lancache_channel` 1177-1182,1202-1203
Bleibt (retain): I-0079
Abweichungen: I-0080: Zweite Bestätigung im Preset- und im Prompt-Pfad mit unterschiedlicher Bedingung (Preset z

## EG-090 (U-05) Nachweis E-0075
Verhalten: nein
Owner: I-0282 · I-0282 `lancache_image_refs_for_tag` 5173–5202
Zu ändernde Stellen (3):
- S1: I-0225 `assert_resolved_image_tag_platform_supported` 4184
- S2: I-0275 `lancache_channel_ref_pass` 4958,4992
- S3: I-0281 `channel_stack_commit` 5152
Bleibt (retain): I-0282@5196-5200
Abweichungen: I-0225: Prüft nur das dns-Image (Literal dns), andere Images des Stacks nicht (statisch) / I-0275: Fehlerklasse über den Text 'not found' (Werkzeug-/Versionsabhängig; statisch). Hilfetext p / I-0281: jq ohne vorherige Installationsprüfung: fehlt jq, scheitert 'jq -e' (127), revs bleibt lee / I-0282: Frühere Kanalnamen gelten hier nicht als Kanal (nur release-Zeilen 'channel') und würden a

## EG-091 (U-05) Nachweis E-0075
Verhalten: nein
Owner: I-0274 · I-0274 `plain_digest` 4937–4947
Zu ändernde Stellen (3):
- S1: I-0225 `assert_resolved_image_tag_platform_supported` 4186-4195
- S2: I-0275 `lancache_channel_ref_pass` 4959,4989-4991
- S3: I-0281 `channel_stack_commit` 5114-5120,5152-5158
Bleibt (retain): I-0274
Abweichungen: I-0225: Prüft nur das dns-Image (Literal dns), andere Images des Stacks nicht (statisch) / I-0275: Fehlerklasse über den Text 'not found' (Werkzeug-/Versionsabhängig; statisch). Hilfetext p / I-0281: jq ohne vorherige Installationsprüfung: fehlt jq, scheitert 'jq -e' (127), revs bleibt lee

## EG-092 (U-05) Nachweis E-0075
Verhalten: J-31
Owner: I-0266 · I-0266 `lancache_channel_code_ref` 4830–4849
Zu ändernde Stellen (3):
- S1: I-0347 `channel_checkout_target` 7431-7434
- S2: I-0355 `channel_code_checkout` 7531-7533
- S3: I-0359 `update_code_plan` 7671
Bleibt (retain): I-0266
Abweichungen: I-0347: Lokale Arbeit wird hier nur als getrackte Änderung erkannt; I-0357 prüft zusätzlich lokale / I-0355: Ergebnis über drei Globale statt über Ausgabe oder Nameref (vgl. I-0324). Prüfung 'eigener / I-0359: Die Planfunktion hat über pin_channel_stack (I-0280, export LANCACHE_CHANNEL_PINS) einen S

## EG-093 (U-05) Nachweis E-0075
Verhalten: nein
Owner: I-0279 · I-0279 `channel_pins_head` 5074–5084
Zu ändernde Stellen (3):
- S1: I-0280 `pin_channel_stack` 5097,5099,5101
- S2: I-0281 `channel_stack_commit` 5111
- S3: I-0282 `lancache_image_refs_for_tag` 5185-5186
Bleibt (retain): I-0279
Abweichungen: I-0280: Parameterübergabe an I-0273 über dynamisches Scoping von local LOCK_REPO (implizite Kopplu / I-0281: jq ohne vorherige Installationsprüfung: fehlt jq, scheitert 'jq -e' (127), revs bleibt lee / I-0282: Frühere Kanalnamen gelten hier nicht als Kanal (nur release-Zeilen 'channel') und würden a

## EG-119 (U-05) Nachweis E-0078 (meiste Treffer)
Verhalten: nein
Owner: I-0187 · I-0187 `sync_repo_to_code_ref` 3499–3516
Zu ändernde Stellen (1):
- S1: I-0340 `rollback_stack_update` 7270-7275
Bleibt (retain): I-0187
Abweichungen: I-0187: pin_channel_stack läuft vor channel_ref_commit (Fetch und Ref-Prüfung), Rückgabe ungeprüft / I-0340: Nimmt die dem Namen nach neueste config-Sicherung in BACKUP_ROOT, nicht die in diesem Lauf

## EG-120 (U-05) Nachweis E-0098 (meiste Treffer)
Verhalten: nein
Owner: I-0360 · I-0360 `update_repo_and_resume` 7694–7717
Zu ändernde Stellen (4):
- S1: I-0355 `channel_code_checkout` 7534
- S2: I-0356 `install_repo_follow_channel` 7549-7563
- S3: I-0358 `switch_channel_dir_and_resume` 7620,7644-7650
- S4: I-0359 `update_code_plan` 7686-7691
Bleibt (retain): I-0360
Abweichungen: I-0355: Ergebnis über drei Globale statt über Ausgabe oder Nameref (vgl. I-0324). Prüfung 'eigener / I-0356: SCRIPT_DIR und Link werden als Text verglichen, ohne Normalisierung (statisch) / I-0358: Kopiert mit cp -p, neben copy_with_attributes I-0305 und write_file_atomically (dritter Ko / I-0359: Die Planfunktion hat über pin_channel_stack (I-0280, export LANCACHE_CHANNEL_PINS) einen S

## EG-121 (U-05) Nachweis E-0078 (meiste Treffer)
Verhalten: nein
Owner: I-0253 · I-0253 `derive_release_archive_image_tag` 4627–4696
Zu ändernde Stellen (9):
- S1: I-0156 `runtime_env_file_for_install_dir` 2563
- S2: I-0175 `restore_quickstart_mounts` 2956
- S3: I-0212 `config_prod_edited_files` 3968
- S4: I-0347 `channel_checkout_target` 7418
- S5: I-0353 `ensure_channel_checkout` 7492
- S6: I-0355 `channel_code_checkout` 7518,7534
- S7: I-0358 `switch_channel_dir_and_resume` 7620
- S8: I-0359 `update_code_plan` 7666
- S9: I-0366 `perform_stack_update_flow` 7942
Bleibt (retain): I-0253@4638-4662
Abweichungen: I-0156: Lesend benannte Auflösefunktion verschiebt Dateien als Nebeneffekt, auch in $(...) (Auftra / I-0175: Plan-Einträge mit '/' getrennt, ein Pfad mit '/' würde falsch zerlegt (3014; statisch, ger / I-0253: safe.directory wird aus dem Text der git-Fehlermeldung abgeleitet; bei anderer Locale grei / I-0347: Lokale Arbeit wird hier nur als getrackte Änderung erkannt; I-0357 prüft zusätzlich lokale / I-0355: Ergebnis über drei Globale statt über Ausgabe oder Nameref (vgl. I-0324). Prüfung 'eigener / I-0358: Kopiert mit cp -p, neben copy_with_attributes I-0305 und write_file_atomically (dritter Ko / I-0359: Die Planfunktion hat über pin_channel_stack (I-0280, export LANCACHE_CHANNEL_PINS) einen S / I-0366: Mutationen vor Guard, Sicherung und Baseline: Quickstart-Migration (7820), ensure_docker_u

## EG-122 (U-05) Nachweis E-0078 (meiste Treffer)
Verhalten: nein
Owner: I-0188 · I-0188 `channel_ref_commit` 3517–3540
Zu ändernde Stellen (2):
- S1: I-0187 `sync_repo_to_code_ref` 3509
- S2: I-0281 `channel_stack_commit` 5109-5110
Bleibt (retain): I-0188
Abweichungen: I-0187: pin_channel_stack läuft vor channel_ref_commit (Fetch und Ref-Prüfung), Rückgabe ungeprüft / I-0188: Lesend benannte Funktion mit Mutation (fetch --prune ändert Refs), wie I-0156 (Auftrag §10 / I-0281: jq ohne vorherige Installationsprüfung: fehlt jq, scheitert 'jq -e' (127), revs bleibt lee

## EG-123 (U-05) Nachweis E-0078 (meiste Treffer)
Verhalten: nein
Owner: I-0355 · I-0355 `channel_code_checkout` 7508–7539
Zu ändernde Stellen (1):
- S1: I-0358 `switch_channel_dir_and_resume` 7618,7628,7642
Bleibt (retain): I-0355
Abweichungen: I-0355: Ergebnis über drei Globale statt über Ausgabe oder Nameref (vgl. I-0324). Prüfung 'eigener / I-0358: Kopiert mit cp -p, neben copy_with_attributes I-0305 und write_file_atomically (dritter Ko

## EG-182 (U-05) Nachweis E-0108 (meiste Treffer)
Verhalten: nein
Owner: I-0256 · I-0256 `resolve_lancache_image_registry` 4715–4728
Zu ändernde Stellen (1):
- S1: I-0257 `resolve_lancache_image_prefix` 4729–4740
Bleibt (retain): I-0256
Abweichungen: I-0257: Fallback aus der Repo-URL mit Literal 'https://github.com/', die Registry dagegen aus SOT

## EG-192 (U-05) Nachweis E-0111 (meiste Treffer)
Verhalten: nein
Owner: I-0260 · I-0260 `lancache_tag_kind` 4769–4782
Zu ändernde Stellen (2):
- S1: I-0249 `validate_lancache_image_tag` 4560
- S2: I-0291 `migrate_env_for_update` 5413
Bleibt (retain): I-0260@4779
Abweichungen: I-0249: Grammatik zusätzlich als Fehlertext ('40-hex', 'vX.Y.Z / vX.Y.Z-rc.N') neben der SOT-Regex / I-0260: 'fixed' per Glob (sha-*, v[0-9]*), I-0247/I-0248 prüfen dieselbe Frage per SOT-Regex (zwei / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St

