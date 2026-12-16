#!/usr/bin/env python3
# Baut die Zeile F-016 Liste v2 (ersetzt v1 aus Fragenliste v37-v42).
# Grundlage: E-0132 (Abgleich), E-0130, E-0131, E-0133, E-0114 §3/§3a/§8.
# Texte bestätigter Einträge kommen aus v1 (.arbeit/f016_build.py), berichtigte sind hier neu gefasst.
# argv[1] = Ausgabe Zeile, argv[2] = Ausgabe CSS.
import sys, os

here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, "f016_build.py"), encoding="utf-8").read()
ns = {}
exec(src[:src.index("def tr(")], ns)
C = ns["C"]
V1 = {r[0]: r for r in ns["KORR"] + ns["GRUND"]}
x = {}
exec(open(os.path.join(here, "f016_v2_gprw.py"), encoding="utf-8").read(), x)
GP, RW, A_EXTRA, C_RW = x["GP"], x["RW"], x["A_EXTRA"], x["C_RW"]

# Belegart und Originalbeleg je Eintrag (E-0132 §1)
BELEG = {
 "J-01": ("BF-001/002/003, V-6", "S"), "J-02": ("BF-004, V-79", "S"), "J-03": ("E-0113 §8 Nr. 16, EG-005", "C"),
 "J-05": ("V-18", "S"), "J-06": ("ED-10, EG-070", "C"), "J-09": ("BF-014", "S"),
 "J-11": ("BF-007, E-0116 A6b", "S"), "J-12": ("BF-016 (V-91); V-14 Verdacht", "S; V-14 C"),
 "J-13": ("V-37", "C"), "J-14": ("BF-013 (V-81), V-82, V-83, V-85", "S (BF-013), sonst C"),
 "J-15": ("EG-158", "C"), "J-16": ("ED-5/ED-6, V-25, V-26, E-0115", "S, Rust C"),
 "J-17": ("BF-005, V-57, V-58", "S, V-57/58 C"), "J-18": ("BF-011, V-78, E-0130 §1", "S"),
 "J-20": ("EG-023, EG-041, EG-126", "C"), "J-21": ("V-3, E-0130 §2", "C"), "J-23": ("EG-074", "C"),
 "J-25": ("EG-191, V-75, E-0126", "S"), "J-26": ("EG-048", "C"), "J-27": ("BF-008", "S"),
 "J-28": ("BF-010", "S"), "J-29": ("BF-012, V-80", "S, sonst C"), "J-30": ("V-31, V-61", "S (V-31), V-61 C"),
 "J-31a": ("EG-092, V-4 (BF-027), E-0129 §3", "S"), "J-32": ("V-5, V-28, V-29, V-72 (BF-024), V-77", "S (E-0128), sonst C"),
 "J-33": ("V-44 bis V-47, E-0131 §4", "C"), "J-34": ("V-30, V-33, V-48 bis V-51, BF-018/019/020, E-0131 §1", "S (E-0123: Aufruf belegt, Wirkung nicht), sonst C"),
 "J-35": ("V-1 (BF-025), V-2 (BF-026), V-59, V-88", "S (E-0129), sonst C"),
 "J-36": ("V-53 bis V-56 (BF-023)", "S (E-0127, Zustand belegt), sonst C"),
 "J-37": ("EG-077, V-64, V-65, V-68", "C"), "J-39": ("V-17, V-35, V-38–V-40, V-70, V-71, V-86, V-87", "S (V-17, V-70, V-71), sonst C"),
 "J-40": ("V-27, V-32, V-34, V-63, V-73, V-74, K-017", "S (V-27), sonst C"),
 "J-41": ("V-19, V-20, V-24, V-9", "S (V-24, Compose 5.8.0 und 2.26.1), sonst C"),
 "J-42": ("V-10, V-11, V-13", "C"), "J-43": ("V-42", "C"), "J-44": ("E-0122 §4 Punkt 3, V-84, E-0131 §5", "S (Mechanismus), C"),
 "J-45": ("EG-030", "C"), "J-47": ("EG-073, I-0059", "C"), "J-48": ("EG-101, V-28", "C"), "J-49": ("EG-129", "C"),
 "J-50": ("EG-176", "C"), "BF-017": ("E-0118 §4a", "S"), "AX-001": ("E-0121 §3", "S"),
}

# Zuständiger Code je Eintrag (Owner aus E-0114 §8 / Anhang A)
CODE = {
 "J-01": C("_compose_parse_env_value") + ", Bundle " + C("create-logs-for-issue"), "J-02": "Schreiber I-0136, Leser I-0120",
 "J-03": C("with_env_lock") + "-Schreibweg", "J-05": "EG-131, Install-Schreiber", "J-06": "EG-070",
 "J-09": C("assert_prebuilt_image_platform_supported") + " gegen SOT " + C("platform_arch"),
 "J-11": "Checkout-Owner I-0187 (" + C("ensure_channel_checkout") + ")", "J-12": "Checkout-Owner I-0253",
 "J-13": "Stack-Verzeichnis I-0154/I-0174", "J-14": "EG-177, EG-032 (" + C("backup_cleanup") + ", Restore-Handler)",
 "J-15": "EG-158, Compose-Interpolation", "J-16": "Bind-Regel I-0217", "J-17": "Weiterleitungs-Prüfung (Bash), Vorbild Rust",
 "J-18": C("migrate_proxy_security_mode_for_update") + " 2337–2351", "J-20": "Owner der jeweiligen Prüfung (EG-023/041/126)",
 "J-21": "Kea-URL 8998–9009, " + C("host_port"), "J-23": "I-0074", "J-25": "Entpacker I-0307", "J-26": "Link-Setzer I-0354",
 "J-27": "Pfadauflösung der Migration", "J-28": "Rollenteil " + C("prod_state_role_sub"), "J-29": "Migration (EG-134)",
 "J-30": "Migration (EG-134)", "J-31a": "I-0266", "J-32": C("with_env_lock") + " (EG-005, EG-101)",
 "J-33": "EG-055, " + C("stack_up") + " I-0369, " + C("pause_convergence_until_exit"),
 "J-34": C("cmd_secondary") + " Phasen 0–5 (E-0131 §1), EG-006/138/144", "J-35": "EG-054, EG-056",
 "J-36": "EG-152, EG-153, " + C("ensure_host_ipv4") + " 848", "J-37": "Bool-Leser (EG-077)", "J-39": "EG-179",
 "J-40": "EG-014, K-017", "J-41": "Leser I-0120 (EG-094/109/127)", "J-42": "Paketinstallation I-0088",
 "J-43": "Update-Migration, I-0201", "J-44": "sieben Stellen 2179, 2202, 2265, 2267, 2459, 6282, 8048",
 "J-45": "Meldungen I-0010", "J-47": "I-0059", "J-48": "EG-101", "J-49": "I-0148", "J-50": "I-0378",
 "BF-017": "Meldungen I-0010", "AX-001": "Bash-Guard Zeile 11",
}

# Neu gefasste Texte (titel, heute, danach) für berichtigte Einträge (E-0132 §1)
NEU = {
 "J-01": ("Lesen der " + C(".env") + " wie Docker Compose",
  "setup.sh liest die " + C(".env") + " mit einer eigenen, engeren Grammatik als Compose. Das Issue-Bundle von " + C("create-logs-for-issue") + " (" + C("compose-config.txt") + ", 8677, und die Kopie der Datei) übersieht beim Schwärzen manche Zeilenformen.",
  "Ein Leser folgt der Compose-Grammatik. Die Schwärzung im Issue-Bundle findet alle Zeilenformen."),
 "J-11": ("Lokalen Commit im verwalteten Kanalordner nicht verwerfen",
  "Geänderte getrackte Dateien erkennt " + C("require_clean_repo") + " schon heute und bricht ab. Ein lokaler Commit auf dem Kanal-Branch geht beim Wechsel (" + C("git checkout -B") + ") verloren, er steht danach nur noch im Reflog.",
  "Vor dem Wechsel wird geprüft, ob der Kanal-Branch Commits hat, die der Ziel-Ref fehlen. Wenn ja, Abbruch mit Hinweis, wie heute bei getrackten Änderungen. Ein ausdrücklich gewählter lokaler Checkout wird nach F-014 ohnehin nicht zurückgesetzt (Teil A)."),
 "J-12": ("„Vor Ort installieren“ nur im eigenen Checkout",
  "Ein fremdes Repo wird als „in place“ erkannt, der Abbruch kommt erst später (BF-016). Verdacht V-14: Nur I-0253 vertraut einem fremd besessenen Checkout für zwei Aufrufe, die übrigen git-Aufrufe brechen ab. Erreichbar nur als root ohne " + C("SUDO_UID") + " des Besitzers, Ende-zu-Ende nicht ausgeführt.",
  "Die Bedingung prüft der Checkout-Owner am Anfang, eine Regel für alle git-Aufrufe."),
 "J-14": ("Abbruch per Signal in Restore, Backup und Update-Rückbau richtig melden",
  "Restore: Nach einem Signal startet der teilweise wiederhergestellte Stack (BF-013). Backup: Nach einem Signal meldet " + C("backup_cleanup") + " „The backup is complete …“ (6215). Update-Rückbau: " + C("rollback_update_after_env_failure") + " meldet nach einem Signal „(exit 0)“ (4487, 4489). Arbeitsdateien bleiben liegen.",
  "Ein Abschlussflag statt " + C("$?") + " und ein Aufräumrahmen für Arbeitsdateien. Nach einem Signal steht eine Abbruchmeldung da."),
 "J-18": ("Proxy-Zugriffsregel " + C("strict") + " nicht still umschreiben",
  C("PROXY_SECURITY_MODE=strict") + " wird bei leerem " + C("PROXY_ALLOWED_CLIENT_CIDRS") + " beim Update auf den Standardmodus umgeschrieben, nur mit „Migrated legacy …“ (2347–2349).",
  "Regel aus dem Schema. Bei Widerspruch Meldung, keine stille Änderung."),
 "J-21": ("IPv6-Adresse in " + C("KEA_CTRL_ADDRESS") + " in eckigen Klammern",
  "Eine IPv6-Adresse in " + C("KEA_CTRL_ADDRESS") + " landet ohne Klammern in der Kea-URL (9009). Das SOT-Schema " + C("ip") + " lässt IPv6 zu. Nur die Form ist belegt, ob die URL dann scheitert, ist nicht geprobt.",
  "Klammern wie bei " + C("host_port") + "."),
 "J-33": ("Erneuter Install über laufende Installation",
  "Die " + C(".env") + " wird ohne Kopie überschrieben (V-44). Nach einem Abbruch bleibt die UI offen (V-45). Neue Werte erreichen die Dienste nicht, weil " + C("start") + " auf laufende Units nichts tut (V-46). Der Converge-Tick läuft weiter (V-47).",
  "Kopie der " + C(".env") + " vor dem Überschreiben (ohne alte " + C(".env") + " fehlt nur der Rückweg). Pause der Konvergenz wie beim Update. Start über " + C("stack_up") + " ohne " + C("--force-recreate") + ": Compose erneuert nur geänderte Dienste. Kein vorsorglicher Neustart."),
 "J-34": ("Secondary-Install: Vorschau, Registrierung und Fehler danach trennen",
  "Vor dem ersten Kontakt zum Primary können Voraussetzungen Docker neu starten (BF-018) und Checkout und " + C("current") + " wechseln (BF-019). Die Registrierung (10113) kommt vor den letzten Antwortprüfungen (BF-020). " + C("--rotate") + " verwirft Werte, gestoppte Container werden gestartet, das Token steht in der Prozessliste.",
  "Reihenfolge: lokale Prüfungen und Vorschau ohne Wirkung → alle Prüfungen gegen das Vorschau-Kit → Registrierung → Schreiben, Pull, Start. Jede Fehlermeldung nach der Registrierung nennt sie und den Weg: erneut ausführen ersetzt den Eintrag, oder in der Admin-UI des Primary entfernen. Einen stillen Rückbau am Primary gibt es nicht (dafür fehlt eine Primary-API, D10)."),
 "J-36": ("Alle gebundenen Ports und Adressen vorab prüfen",
  "Geprüft wird nur " + C("DNS_PORT") + ". Eine " + C("%dev") + "-Bindung gilt als frei, " + C("IP_HTTP") + " wird nicht am Host geprüft. Mit Terminal fügt der Wizard eine IP hinzu, die im LAN schon einem anderen Gerät gehört (BF-023).",
  "Port- und Adressprüfung für alle gebundenen Ports. Die LAN-Duplikatprüfung hängt an C7 (" + C("arping") + "). Die Adressprüfung ohne Terminal ist Teil A."),
 "J-44": ("Sieben Stellen: Fehler weitergeben statt teils verschlucken",
  V1["J-44"][2],
  C("|| return $?") + ": Der Fehler geht an den Aufrufer. Nur 8048 (" + C("stack_up") + ") berührt den Start. Der Exitcode bei ungesundem Start ist J-55 (Teil A)."),
 "J-07": None,
}

def entry(nr):
    if nr in NEU and NEU[nr]:
        t, h, d = NEU[nr]
    else:
        r = V1[nr]
        t, h, d = r[1], r[2], r[3]
    return nr, t, h, d

# Teil B nach Charge, Reihenfolge der Umsetzung (E-0114 §3)
# (charge, titel, gegenprobe_S, rueckweg, eintraege)
CHARGEN = [
 ("U-02", ".env lesen, schreiben, sperren",
  "Alle Zeilenformen aus BF-001/002 gegen " + C("docker compose config --environment") + " (S, build-tools-Image); Schreiben unter Parallelität (S)",
  "Format bleibt " + C("KEY=Wert") + ", die vorige Fassung liest es. Sicherung der " + C(".env") + " vor jedem Schreiben bleibt",
  ["J-01", "J-02", "J-03", "J-41", "J-32"]),
 ("U-03", "SOT und Zustandswurzel", "Pfade und Vorgaben für Primary, Secondary, Quickstart vorher/nachher gleich (S)", "keine Datenänderung", []),
 ("U-01", "Hilfen, Abfragen, Ausgabe", C("list-prompts") + " vorher/nachher gleich; Ausgabe je Befehl ohne Terminal (S)", "nicht nötig, nur Texte",
  ["J-37", "J-45", "BF-017"]),
 ("U-04", "Bootstrap, Plattform, Pakete", "Plattform je " + C("uname -m") + "; Bootstrap-Fälle im build-tools-Image, " + C("--network none") + " (S)", "Installierte Pakete bleiben installiert, wie heute",
  ["J-09", "J-42", "J-35"]),
 ("U-05", "Repository, Kanäle, Images", "Funktionsproben mit echter SOT je Kanal/Tag/Pin-Kombination (S)", "kein Datenformat betroffen",
  ["J-11", "J-20", "J-31a"]),
 ("U-06", "Installationspfad, Compose, Stack", "Pfad logisch/kanonisch; Compose-Projektname vorher/nachher gleich (S)", "nicht nötig. J-13: Eine ältere Fassung könnte einen zweiten Stack sehen (E-0114 §3a U-06)",
  ["J-12", "J-13"]),
 ("U-07", "Units und Lebenszyklus", "Unit-Dateien vorher/nachher byte-gleich; Signal-Probe für Restore (S)", "Die vorige Fassung schreibt Units beim nächsten " + C("install") + "/" + C("update") + " in ihrer Form",
  ["J-14", "J-39"]),
 ("U-08", "Rollen, Netz, HTTPS", "Bind/Port-Probe; Secondary gegen Primary-Stub: Registrierung erst nach allen Prüfungen, Zustand von außen gelesen (S)", "Keine Datenänderung. Eine Registrierung am Primary nimmt setup.sh nicht zurück (E-0131 §1)",
  ["J-15", "J-16", "J-33", "J-34", "J-36"]),
 ("U-09", "DNS und DHCP", "Upstream-Regel: dieselben Fälle in Bash und Rust; Kea-URL mit IPv6 (S)", "nicht nötig",
  ["J-17", "J-18", "J-21", "J-47"]),
 ("U-10", "Secrets", "Vorhandene Secrets bleiben byte-gleich (S)", "Ein neu erzeugtes Secret ist nicht umkehrbar; Sicherung der " + C(".env") + " vor jeder Erzeugung bleibt",
  ["J-23", "J-43"]),
 ("U-11", "Update, Backup, Restore", "Altes Archiv mit neuer Fassung und neues mit alter Fassung zurückspielen (S)", "Archivformat bleibt " + C("tar"),
  ["J-25", "J-26", "J-40"]),
 ("U-12", "Migration", "Je historischem Layout (v0.4.0, quickstart, flach): " + C(".env") + " und Pfade vorher/nachher (S)", "Die vorige Fassung schreibt J-29/J-30-Schlüssel wieder; Einweg-Migrationen wie heute, alter Ort bleibt in der Sicherung",
  ["J-05", "J-06", "J-27", "J-28", "J-29", "J-30", "J-48", "J-49", "J-50"]),
 ("U-13/U-14", "Fehlervertrag und ShellCheck", "Hilfe, Aliase, unbekanntes Kommando, Exitcode je Befehl vorher/nachher (S); ShellCheck null Befunde", "nicht nötig",
  ["J-44", "AX-001"]),
]

def row_b(nr):
    nr, t, h, d = entry(nr)
    beleg, art = BELEG[nr]
    return (f"<tr><td class=\"id\">{nr}</td><td><b>{t}</b></td><td>{h}</td><td>{d}</td>"
            f"<td>{CODE[nr]}</td><td>{beleg}</td><td>{art}</td><td>{GP[nr]}</td><td>{RW[nr]}</td></tr>")

def teil_b():
    head = ("<tr><th>Nr</th><th>Punkt</th><th>Heute</th><th>Danach</th><th>Zuständiger Code</th>"
            "<th>Originalbeleg</th><th>Belegart</th><th>Gegenprobe</th><th>Rückweg</th></tr>")
    out = ["<table class=\"sub\">", head]
    for ch, titel, gp, rw, items in CHARGEN:
        if not items:
            continue
        out.append(f"<tr><td class=\"id\" colspan=\"9\" style=\"text-align:left\"><b>{ch} {titel}</b> · "
                   f"Gemeinsame Probe der Charge: {gp}; am echten Stack (R) in P11</td></tr>")
        out += [row_b(n) for n in items]
    out.append("</table>")
    return "".join(out)

# Teil A: entschieden (nr, punkt, quelle_woertlich, umsetzung)
TEIL_A = [
 ("A-1", "Falsche Rolle schaltet " + C("current") + " nicht um (BF-021 Teil current, P-W3-1, BF-019)",
  "F-014: „Ein Aufruf für die falsche Rolle darf current nicht umschalten.“ F-016: P-W3-1 „als Reihenfolgefehler mit Schreibpfad, vorheriger Rollenprüfung und Rückweg führen“",
  "Rolle aus der " + C(".env") + " des bisherigen Ziels von " + C("current") + " lesen und vor Klon, Umschalten und Schreiben mit der verlangten Rolle vergleichen. Rückweg: " + C("current") + " zurück auf das vorige Ziel (E-0130 §4). Belegt ist nur: " + C("current") + " wechselte und blieb (S, von außen). Gegenprobe: Prüfsumme der Secondary-" + C(".env") + " vorher/nachher."),
 ("A-2", "Kanalwechsel: Umschaltzeitpunkt nach Prüfung und Download",
  "F-014: „Lege für einen Kanalwechsel den Umschaltzeitpunkt und die Wiederherstellung dar.“",
  "Heute wird " + C("current") + " vor Pull und Neustart umgeschaltet (7644). Neu: unmittelbar vor dem Stopp des alten Stacks. Rückweg wie heute (7241–7254). E-0133 §4."),
 ("A-3", C("setup.sh") + " oben in " + C("/opt/lancache-ng"),
  "F-014: „setup.sh oben“",
  "Link " + C("/opt/lancache-ng/setup.sh") + " → " + C("current/setup.sh") + ", gesetzt vom Owner von " + C("current") + " im selben Schritt. Rückweg: Link löschen. E-0133 §3 N1."),
 ("A-4", "Ausgewählte lokale Quelle bleibt (J-54)",
  "F-014: „Setze den ursprünglichen Checkout nicht zurück und ersetze die gewählte Quelle nicht still durch einen anderen Stand aus dem Netz.“",
  "Lokales " + C("install") + " aus Checkout oder Archiv installiert diese Quelle in die Struktur unter " + C("/opt/lancache-ng") + ", ohne zweiten Klon (V-99)."),
 ("A-5", "Skript und SOT aus derselben Ref, Werkzeug vor dem ersten Download (J-08, J-52)",
  "F-014: „Ohne lokale Quelle gehört der dokumentierte Download zum ausdrücklich gestarteten Bootstrap.“ „Ein Aufruf ohne Befehl zeigt Hilfe.“",
  "SOT kommt aus derselben Ref wie das Skript (BF-009). " + C("curl") + " wird vor dem ersten Download geholt; die Hilfe ohne Befehl (heute schon, 10351) braucht keinen SOT-Download, soweit der Hilfetext keine SOT-Werte nennt (V-96)."),
 ("A-6", "Code-Ref und Image-Wahl getrennt, Widerspruch vor Änderungen melden (J-31b, J-10)",
  "F-014: „LANCACHE_SETUP_GIT_REF wählt den Quellcode … Prüfe, dass Quelle und Images zusammenpassen, und melde Widersprüche vor Änderungen.“",
  C("LANCACHE_SETUP_GIT_REF") + " wählt nur den Code. Kanal und Tag werden vor jeder Änderung gegen den Code geprüft, ein Widerspruch bricht mit Meldung ab (BF-006, V-16)."),
 ("A-7", "Cache-Größe nur in ganzen GiB (J-07)",
  "F-016: „nur ganze GiB; Altwert unverändert sichern, nicht darstellbare Einstellung dokumentieren, keine stille Rundung.“",
  "Exakt darstellbar (" + C("2g") + ", " + C("2048m") + ") → " + C("CACHE_MAX_GB") + ". Nicht darstellbar (" + C("500m") + "): " + C("CACHE_MAX_SIZE") + " bleibt unverändert in der " + C(".env") + " und in der Sicherung, " + C("CACHE_MAX_GB") + " wird nicht gesetzt, eine Warnung nennt Altwert und den nun geltenden Standard. Heute geschieht dasselbe ohne Meldung (" + C("cache_size_gb_from_env") + " 4121, 5554–5558)."),
 ("A-8", "Ungesunder Start ist kein Erfolg (J-55)",
  "F-016: „ein fehlgeschlagener Gesundheitscheck ist kein Erfolg; fehlender Altstand betrifft nur den Rollback.“",
  "Primary-Install (11372, 11406) und Secondary ohne Altstand (10264) enden heute mit Exitcode 0. Neu: Exitcode ≠ 0 mit Fehlermeldung. Ohne Altstand entfällt nur das Zurückstarten (E-0131 §3)."),
 ("A-9", "Eigene Secondary-Adressen auch ohne Terminal vor der Registrierung prüfen",
  "F-016: „eigene Secondary-Adressen auch ohne Terminal vor der Registrierung prüfen“",
  "Die Prüfung „Adresse liegt auf dem Host“ (" + C("ensure_host_ipv4") + " 848) läuft auch ohne Terminal, vor 10113. Ohne Terminal Abbruch statt " + C("ip addr add") + " (E-0131 §2)."),
]

def teil_a():
    head = "<tr><th>Nr</th><th>Punkt</th><th>Quelle (wörtlich)</th><th>Wirkung und zuständiger Code</th><th>Belegart</th><th>Gegenprobe</th><th>Rückweg</th></tr>"
    return ("<table class=\"sub\">" + head + "".join(
        f"<tr><td class=\"id\">{a}</td><td><b>{b}</b></td><td>{c}</td><td>{d}</td>"
        f"<td>{A_EXTRA[a][0]}</td><td>{A_EXTRA[a][1]}</td><td>{A_EXTRA[a][2]}</td></tr>" for a, b, c, d in TEIL_A)
        + "</table>")

# Teil C: echte Entscheidungen (nr, frage, optionen, empfehlung, ohne_antwort)
TEIL_C = [
 ("C-1", "Eine Rolle je Host (D09), dazu: Primary-Install neben einem Secondary ablehnen (BF-021 Rest)",
  "(a) Vertrag gilt ausdrücklich, ein Wächter „Host frei für diese Rolle“ für beide Rollen. (b) Koexistenz als neue Betriebsart (Compose, SOT, UI).",
  "(a). Beide Rollen nutzen dasselbe Compose-Projekt " + C("lancache-ng") + " (prod-compose 5).",
  "Kein neuer Wächter auf der Primary-Seite; A-1 verhindert nur das Umschalten von " + C("current") + "."),
 ("C-2", "Aufgabe von " + C("secondary/") + " und Umzug bestehender Secondary",
  "(a) " + C("secondary/") + " ist das Stack-Verzeichnis des Secondary (" + C(".env") + ", " + C(".env.local") + "), Code aus " + C("current") + ", mit Migration nach E-0133 §5. (b) nur Datenort, " + C(".env") + " bleibt im Kanalordner.",
  "(a) mit Migration: Ein Kanalwechsel tauscht dann nur Code. DNS-Daten bleiben unter " + C("pdns/secondary/&lt;name&gt;") + ".",
  "Secondary bleibt in " + C("&lt;kanal&gt;/deploy/prod") + ", kein Umzug."),
 ("C-3", "Update innerhalb eines Kanals: Code erst beim Neustart tauschen (BF-022)",
  "(a) Code im Nachbarordner vorbereiten, beim Neustart tauschen. (b) Stack bis zum Neustart gestoppt (DNS fällt für die Download-Dauer aus). (c) wie heute.",
  "(a), Tauschprobe E-0125 (S).",
  "Die alte UI liest bis zum Neustart neue Vorlagen (E-0125)."),
 ("C-4", C("DHCP_DNS_SERVERS") + " statt Altpaar (J-19)",
  "(a) neuer Schlüssel, Altpaar migrieren: Einweg, die vorige setup.sh-Fassung liest ihn nicht (E-0114 §3a U-09). (b) Altpaar bleibt.",
  "(a), Altpaar bis zum Ende der Migration in der Sicherung.",
  "Altpaar bleibt; Rust liest beides."),
 ("C-5", "Kopien mit anderem Zielnamen (J-38)",
  "(a) Owner " + C("copy_with_attributes") + " bekommt eine Form mit Zielnamen; Gegenprobe: " + C(".bak") + " und " + C(".merged") + " sind danach vorhanden. (b) Nur 7635 über den Owner, die übrigen bleiben " + C("cp -p") + ".",
  "(b): kleinste Änderung, der Owner behält den Quellnamen (Probe j38, E-0130 §3).",
  "Alle Kopien bleiben wie heute."),
 ("C-6", "Host-Dienste bei ungesundem Start",
  "(a) Primary wie Secondary: keine Host-Dienste. (b) Secondary wie Primary: trotzdem einrichten.",
  "(a): Nach A-8 ist der Lauf ohnehin ein Fehler.",
  "Asymmetrie bleibt (EG-055)."),
 ("C-7", "LAN-Duplikatprüfung mit " + C("arping -D") + " (J-36 Teil)",
  "(a) " + C("arping") + " als neues benötigtes Werkzeug, Prüfung vor dem Hinzufügen einer IP. (b) keine Duplikatprüfung.",
  "(a), Probe E-0127 (S, Zustand belegt).",
  "Eine IP, die im LAN belegt ist, kann mit Terminal hinzugefügt werden."),
 ("C-8", "Zwei Fehler außerhalb setup.sh (J-53: Rust " + C("DHCP_PROXY_BOOT_FILENAME") + ", Compose " + C("restart: always") + ")",
  "(a) eigene Änderung außerhalb des setup.sh-PR. (b) im setup.sh-PR.",
  "(a), Auftrag Z. 72.", "Meldung D10-08 bleibt."),
 ("C-9", "Ablageort der Audit-Anleitung (D15)",
  "(a) " + C("docs/policy/setup-sh-audit.md") + ". (b) Abschnitt in " + C("docs/policy/naming-conventions-policy.md") + ".",
  "(a).", "Anleitung bleibt im Scratch, §18 offen."),
 ("C-10", "Dauerhafte Wächter (U-15) im Repo",
  "(a) Tests unter " + C("tests/") + ", die setup.sh von außen prüfen; setup.sh selbst bleibt ohne CI-Abhängigkeit. (b) Proben bleiben im Scratch.",
  "(a) für die Verträge aus E-0113 §13.", "Proben nur im Scratch, keine Wächter im Repo (Auftrag §14.1)."),
]

def teil_c():
    head = "<tr><th>Nr</th><th>Entscheidung</th><th>Möglichkeiten</th><th>Empfehlung</th><th>Rückweg der Empfehlung</th><th>Ohne Antwort</th></tr>"
    return ("<table class=\"sub\">" + head + "".join(
        f"<tr><td class=\"id\">{a}</td><td><b>{b}</b></td><td>{c}</td><td>{d}</td><td>{C_RW[a]}</td><td>{e}</td></tr>" for a, b, c, d, e in TEIL_C)
        + "</table>")

HINWEIS = [
 ("J-22", "bleibt: Kea-Rückweg in Bash"),
 ("J-51", "bleibt: Passwort-Hash in Bash, solange der Rust-Weg im alten UI-Image fehlt"),
 ("J-46, EG-049, EG-143", "Zusammenführung ohne Verhaltensänderung"),
 ("J-39", "Präzisierung V-70: Ausgeschaltet ist der Converge-Timer. UI-Änderungen greifen dann erst beim nächsten " + C("compose up") + ", das Auto-Update lässt sich nicht mehr einschalten"),
 ("Backup", "Ungesunder Neustart nach einem Backup bleibt Warnung mit Exitcode 0: Das Backup selbst ist gelungen (E-0131 §3)"),
 ("D10", "Meldungen an andere Owner (Liste in " + C("01-work-status.md") + ")"),
]

n_b = sum(len(c[4]) for c in CHARGEN)
frage = (
 "<b>F-016 Liste v2: P08-Freigabe für den Umbau von setup.sh (P09).</b> "
 "Diese Liste ersetzt v1 (Fragenliste v37–v42). Abgleich mit den Originalbefunden: E-0132, Layout E-0133.<br><br>"
 "<b>Belegarten:</b> C = Codebefund, S = simulierte Probe (Container, Shim, Stub), R = echter Stack. "
 "Für keinen Punkt gibt es bisher R. R ist jeweils die Gegenprobe in P11. Eine Meldung, die setup.sh oder ein Stub selbst ausgibt, gilt nicht als Beleg einer Wirkung.<br><br>"
 "<b>So antwortest du:</b> Teil A braucht keine Antwort (Einspruch je Nummer möglich). "
 "Teil B je Charge, z. B. <code>ACK U-02, U-05; U-08 ohne J-36</code>. Ein ACK für eine Charge gilt genau für die dort genannten Nummern. "
 "Teil C je Nummer mit Variante, z. B. <code>C-1 a, C-3 c</code>. Nicht Genanntes gilt als nicht freigegeben: Dort bleibt das alte Verhalten.<br>"
 "Diese Liste ist keine pauschale P08-Freigabe. setup.sh bleibt eine eigenständige Kundendatei ohne CI-Abhängigkeit.<br><br>"
 f"<b>A. Bereits entschieden ({len(TEIL_A)})</b>" + teil_a() +
 f"<br><b>B. Technische Korrekturen ({n_b}, nach Charge in Umsetzungsreihenfolge)</b>" + teil_b() +
 f"<br><b>C. Echte Entscheidungen ({len(TEIL_C)})</b>" + teil_c() +
 "<br><b>Nur zur Kenntnis</b><ul>" + "".join(f"<li><code>{n}</code>: {t}</li>" for n, t in HINWEIS) + "</ul>"
)

wartet = ("Der Umbau P09. Ohne Freigabe ändere ich setup.sh nicht. "
          "Mit Teilfreigabe setze ich nur die freigegebenen Chargen und Entscheidungen um.")
belege = ("<ul><li>Abgleich v1 gegen Originalbefunde: E-0132</li><li>Layout F-014: E-0133</li>"
          "<li>Berichtigungen: E-0130, E-0131</li><li>Plan, Chargen, Rückweg: E-0114 §3, §3a, §8</li></ul>")
huerden = ("<ol>"
 "<li>Spezifikation: Z. 556 (P09 erst nach P08), §12.1 Satz 3, §15.2.</li>"
 "<li>Entscheidungen: F-014 und die F-016-Antwort decken Teil A; Teil C ist dort nicht entschieden (E-0132 §2).</li>"
 "<li>Bestand: E-0111 bis E-0133.</li>"
 "<li>AG-CODE-011: Je Punkt ist der zuständige Code benannt.</li>"
 "<li>Native: Compose-Grammatik, " + C("compose up") + " ohne " + C("--force-recreate") + ", Rust als Vorbild.</li>"
 "<li>Recherche: Originalbeleg je Punkt.</li>"
 "<li>Alternativen: Teil C mit Varianten; sonst altes Verhalten.</li>"
 "<li>Verifikation: Belegart je Punkt; R folgt in P11.</li>"
 "<li>Zuständigkeit: Freigabe beim Maintainer (Z. 556, §12.1).</li>"
 "<li>Unvermeidbarkeit: Ohne Freigabe kein P09 und kein PR.</li>"
 "<li>Keine FAQ: weder Auftrag noch Doku beantworten Teil B/C.</li></ol>")
alt = "<ul><li>Ohne Antwort bleibt setup.sh unverändert.</li><li>Teilfreigabe je Charge und je C-Nummer.</li></ul>"
empf = ("<code>ACK " + ", ".join(c[0] for c in CHARGEN if c[4]) + "</code>; "
        + ", ".join(f"<code>{c[0]} {c[3].split(')')[0].strip('(')}</code>" for c in TEIL_C) + ".")
zust = "Auftrag Z. 556 und §12.1 Satz 3: Die Freigabe von P08 und jeder Verhaltenskorrektur liegt beim Maintainer."
folge = "Nach der Antwort: Umbau P09 Charge für Charge, danach Proben P11 (R) und PR gegen current_dev."

def build_row(antwort):
    return ("<tr>\n  <td class=\"id\">F-016</td>\n  <td class=\"st st-open\">OFFEN</td>\n  <td>2026-12-16</td>\n"
            f"  <td class=\"wide\">{frage}</td>\n  <td>{wartet}</td>\n  <td>{belege}</td>\n  <td>{huerden}</td>\n"
            f"  <td>{alt}</td>\n  <td>{empf}</td>\n  <td>{zust}</td>\n  <td>{antwort}</td>\n  <td>{folge}</td>\n</tr>\n")

import re as _re
for _tab in _re.findall(r"<table class=\"sub\">.*?</table>", frage, _re.S):
    for _row in _re.findall(r"<tr>(.*?)</tr>", _tab, _re.S):
        for _c in _re.findall(r"<t[dh][^>]*>(.*?)</t[dh]>", _row, _re.S):
            assert _re.sub("<[^>]+>", "", _c).strip(), _row[:120]
if __name__ == "__main__":
    antwort = open(sys.argv[3], encoding="utf-8").read() if len(sys.argv) > 3 else ""
    row = build_row(antwort)
    open(sys.argv[1], "w", encoding="utf-8").write(row)
    css = ("td.wide { max-width: none; min-width: 1500px; }\n"
           "table.sub { min-width: 0; width: 100%; margin: 6px 0; font-size: .92em; }\n"
           "table.sub th { position: static; text-transform: none; letter-spacing: 0; }\n"
           "table.sub td { max-width: 320px; }\n")
    open(sys.argv[2], "w", encoding="utf-8").write(css)
    print(len(row), len(TEIL_A), n_b, len(TEIL_C))
