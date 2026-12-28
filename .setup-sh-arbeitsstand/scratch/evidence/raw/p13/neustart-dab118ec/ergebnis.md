# Neustart mit zweiter HTTPS-IP, Stand dab118ec, 2026-12-28
Debian-13-Container mit eigenem init und Docker, Installation per curl | bash, HTTPS an. `docker restart` gibt dem Host ein neues eth0, nur eingerichtete Adressen kommen wieder. Kein physischer Host, keine VM.
| Zustand | Container | DNS .10 / .11 | Proxy .10 |
| --- | --- | --- | --- |
| zweite IP im System eingerichtet, vor dem Neustart | alle vier healthy | antwortet / antwortet | 200 |
| zweite IP im System eingerichtet, nach dem Neustart | alle vier healthy | antwortet / antwortet | 200 |
| Einrichtung entfernt, nach dem Neustart fehlt die IP | dns und proxy „Created“, services und ui healthy | keine / keine | keine |
Bei eingerichteter IP meldet setup.sh „already assigned“ und legt nichts an. Fehlt sie, bietet es `ip addr add` an, sagt „not persistent“ und nennt die Dateien für den dauerhaften Eintrag; so schon in v0.3.2.
