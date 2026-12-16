import pathlib
p = pathlib.Path('evidence/E-0114.md')
t = p.read_text(encoding='utf-8')
anchor = '\n## §4 Owner außerhalb von setup.sh (16 Gruppen)\n'
assert t.count(anchor) == 1
block = '''
### §3a Seiteneffekte, Rollback, externe Dateien, Freigaben (Auftrag §13.2, §12.2)

Für jede Charge gilt derselbe **Code-Rückweg**: Revert des Charge-Commits auf dem Arbeitszweig. Vor dem Merge betrifft das keinen Kunden.
Nach dem Merge ist ein Revert ein eigener PR. Die Tabelle nennt deshalb nur, was ein Revert **nicht** zurückholt: Daten, die die neue
Fassung beim Kunden schreibt, und ob die vorige Fassung sie wieder liest. „Externe Dateien“ heißt außerhalb von `setup.sh`
(Auftrag Z. 72, §17 D10). Freigaben: P08-ACK je J-Punkt (§8) und für die Gruppen „nein“/„Parameter“ als Sammelfreigabe mit Einzelausschluss.

| Charge | Seiteneffekte beim Kunden | Daten-Rückweg (§12.2) | Externe Dateien | Freigaben |
| --- | --- | --- | --- | --- |
| U-02 | `.env` wird von einem Schreiber geschrieben; Reihenfolge und Quoting einzelner Zeilen können sich ändern. J-05: Pfadschlüssel stehen nur noch bei Abweichung | Format bleibt `KEY=Wert`; die vorige Fassung liest es. Fehlende Pfadschlüssel löst sie über die SOT-Vorgabe auf (gleicher Wert). Sicherung der `.env` vor jedem Schreiben bleibt (prüfen → sichern → handeln) | keine | J-05, J-06; Sammelfreigabe |
| U-03 | keine Datenänderung; Pfadauflösung an einer Stelle | nicht nötig | keine | J-05, J-06; Sammelfreigabe |
| U-01 | Prompt- und Meldungstexte gleich; `list-prompts` gleich | nicht nötig | keine | J-01 bis J-03, J-37; Sammelfreigabe |
| U-04 | Paketinstallation und Bootstrap; J-52 holt `curl` vor dem SOT-Laden | nicht nötig (keine Projektdaten). Installierte Pakete bleiben installiert, wie heute | keine | J-08, J-09, J-35, J-42, J-52 |
| U-05 | Checkout und Ref-Auflösung; J-31 kann den Vertrag `LANCACHE_SETUP_GIT_REF` berühren | kein Datenformat betroffen | keine | J-10, J-11, J-31 (öffentlicher Vertrag, §12.1 Satz 4) |
| U-06 | Compose-Aufrufe und Container-Ziel; Start-rc | nicht nötig | keine | J-12, J-13; Sammelfreigabe |
| U-07 | Unit-Dateien werden von einem Owner geschrieben | Die vorige Fassung schreibt sie beim nächsten `install`/`update` wieder in ihrer Form. Kein Verlust | keine | J-14, J-39; EG-143 (Parameter) |
| U-08 | Bind-Regel an einer Stelle; J-16 lässt IPv6 für `IP_HTTP` zu (Schema `ip`, Compose-Probe in E-0115) | Ein IPv6-Wert in `.env` wird von der vorigen Fassung abgelehnt (`is_valid_ipv4`). **Rückweg nach J-16 nur mit IPv4-Wert**; im Rückweg-Hinweis nennen | keine | J-15, J-16, J-33, J-34, J-36 |
| U-09 | J-19 schreibt `DHCP_DNS_SERVERS` und migriert das Altpaar | **Einweg:** Die vorige Fassung liest `DHCP_DNS_SERVERS` nicht (setup-base 5601, 9405 lesen nur `DHCP_DNS_PRIMARY`). Rust liest beides (lng.rs 4321–4323), der Dienst bleibt richtig. Nach einem Revert sähe nur setup.sh die DNS-Option leer. Bedingung: Altpaar bis zum Ende der Migration in der Sicherung halten. J-22: Rust `kea-rollback` legt Snapshots an und verdrängt alte (V-98) | keine | J-19 (Einweg ausdrücklich), J-21, J-22 |
| U-10 | Secrets behalten/erzeugen an einer Stelle | **Ein neu erzeugtes Secret ist nicht umkehrbar.** Bedingung: vor jeder Erzeugung Sicherung der `.env` (heute vorhanden, bleibt Validierungspunkt) | J-23 (Rust-Liste) und J-24 (b) wären extern (D10); J-51 hängt am Rust-Owner im Image | J-23, J-24, J-43, J-51 |
| U-11 | Archiv schreiben und entpacken; J-25/J-38 ändern Besitz und Hardlinks beim Entpacken | Archivformat bleibt `tar`; die vorige Fassung liest neue Archive. Bedingung in der Validierung: altes Archiv mit neuer Fassung und neues mit alter Fassung zurückspielen | keine | J-25, J-26, J-35, J-40 |
| U-12 | Migration: J-29 schreibt `.env.local` nicht mehr, J-30 schreibt `UI_BIND_IP` und `DHCP_PROXY_CUSTOM_OPTIONS` nicht mehr, J-48 sichert nur geänderte Schlüssel | J-29/J-30: Die vorige Fassung schreibt die Schlüssel wieder; Compose leitet `UI_BIND_IP` schon heute aus `IP_HTTP` ab (prod-compose 461). J-48: Bei einem Abbruch mitten in der Migration bleiben ungeänderte Schlüssel stehen (gleich). **Einweg-Migrationen** (umbenannte Schlüssel, Umzug `quickstart`) wie heute: Alter Ort bleibt in der Sicherung | keine | J-05, J-06, J-20, J-27, J-29, J-30, J-38, J-48 |
| U-13 | Fehlertexte und Exit-Codes an einer Stelle; J-44 ändert den Fehlervertrag einzelner Prüfungen | nicht nötig | keine | J-44 (nur der Defekt V-84, §6) |
| U-14 | ShellCheck-Form; keine Datenwirkung | nicht nötig | keine | keine eigene (F-006); Defekte über ihre J |
| U-15 | dauerhafte Wächter (Tests, Fixtures) | nicht nötig | **ja:** `tests/` bzw. CI-Dateien. Auftrag §14.1 und Z. 72: nur mit ausdrücklicher Freigabe. Ohne Freigabe bleiben P11-Proben im Scratch, ohne Wächter im Repo | Freigabe U-15 (§14.1) |
| J-53 (keine Charge) | Rust rendert `DHCP_PROXY_BOOT_FILENAME` ungeprüft; Compose `restart: always` | – | **ja:** Rust, SOT-Schema, Compose | D10-Meldung, eigener Auftrag |
'''
t = t.replace(anchor, '\n' + block.strip('\n') + '\n' + anchor, 1)
p.write_text(t, encoding='utf-8', newline='')
