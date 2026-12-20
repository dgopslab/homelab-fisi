# Arbeitsregeln für die öffentliche Homelab-Dokumentation

Die gemeinsamen Regeln für dieses Repository stehen in `AGENTS.md`. Claude Code importiert sie über `CLAUDE.md`.

## Zuständigkeiten und Freigaben

- Dieses Repository ist die Quelle für veröffentlichte technische Inhalte, Tests, Fehlersuche und Grenzen. Die private Projektnotiz führt Roadmap, Lernziele, Abschlusskriterien, CV-Bezug und private Betriebsdetails. Verlinke öffentliche Dateien dort ohne Commit-Hashes.
- Beginne lesend. Zeige vor Änderungen Zweck, betroffene Dateien und einen Diff oder eine eindeutige Vorschau. Warte auf ausdrückliche Zustimmung und die technische Freigabe. Prüfe den Ausgangsstand vor dem Schreiben erneut. Erhalte fremde Änderungen. Keine parallele Bearbeitung derselben Dateien.
- Änderungen an Repository und privater Notiz getrennt freigeben. Löschen, Verschieben und Umbenennen brauchen eigene Zustimmung.
- Schreibende Git-Aktionen nur auf ausdrücklichen Auftrag. Commit und Push getrennt freigeben. Ein lokaler Commit aktualisiert das öffentliche Profil nicht.

## Dokumentation und Prüfungen

1. Fachliche Änderungen in den betroffenen Dokumenten festhalten. Neue Hauptdokumente fortlaufend nummerieren. README, Verweise und nächste Schritte bei Bedarf aktualisieren.
2. Nur geprüfte Ergebnisse als bestätigt darstellen. Offene Ursachen benennen. Pro Prüfung Frage, Befehl, erwartete Beobachtung und Bedeutung erklären. Fachbegriffe beim ersten Auftreten ausschreiben.
3. Sachlich auf Deutsch in der Ich-Form schreiben. Die Rolle von KI im jeweiligen Dokument ehrlich benennen.
4. Keine privaten Domains, Kontonamen, Zugangsdaten, Mailadressen, Tunnelkonfigurationen oder Journalinhalte veröffentlichen. Platzhalter verwenden. Treffer melden, ohne vertrauliche Werte zu wiederholen.
5. Lokalen Abgleich durchführen, sofern freigegeben. Hinweise und ungeprüfte Bereiche nennen. Vor dem Commit Status, vorgemerkte Dateien, den vollständigen Diff und `git diff --cached --check` prüfen. Bei Treffern oder Prüffehlern stoppen.
6. Deutsche Commit-Nachrichten mit passendem Präfix wie `docs:` oder `fix:` verwenden. Keine Co-Authored-By-Zeile.

## Lokaler Abgleich

Die Prüfungen benötigen Bash, Git, GNU grep und Python 3.9 oder neuer.

- `scripts/sync-check.sh [Pfad-zur-Notiz]` prüft lokal den Arbeitsstand, den gespeicherten Stand von `origin/main`, die Dokumentverweise in README und Projektnotiz sowie doppelte Hauptnummern. Alternativ den Pfad über `HOMELAB_NOTE` setzen.
- `scripts/sync-check.sh --remote [Pfad-zur-Notiz]` fragt zusätzlich nach ausdrücklicher Freigabe den aktuellen Stand von `main` bei `origin` ab. Der Vergleich aktualisiert keine lokalen Referenzen. Lokale Commit-Abstände können veraltet sein.
- Rückgabewerte beider Prüfskripte sind 0 für eine abgeschlossene Prüfung ohne Treffer, 1 für Abweichungen und 2 für eine unvollständige Prüfung. Offene Arbeitsänderungen zählen beim Sync-Check als Hinweis.

## Schutz vor versehentlicher Veröffentlichung

Nach dem Klonen die Hooks mit `git config core.hooksPath .githooks` nach Zustimmung lokal aktivieren. Vor dem ersten Commit die wirksame Einstellung und die ausführbaren Hooks prüfen.

`pre-commit` prüft Namen und vollständige vorgemerkte Textdateien, `commit-msg` die Commit-Nachricht. Binärdateien und nicht unterstützte Einträge brauchen eine gesonderte Prüfung und stoppen den Commit. Fehler müssen vor dem Commit geklärt werden. Die Musterprüfung ersetzt keine persönliche Sichtprüfung.

Zusätzliche persönliche Muster lokal unter `git rev-parse --git-path leak-patterns.local` (Ausgabe des Befehls) pflegen. Pro Zeile einen erweiterten grep-Ausdruck verwenden. Persönliche Muster ignorieren bei ASCII-Buchstaben die Groß- und Kleinschreibung. Die allgemeinen Muster behalten ihre bisherigen Regeln. Punkte in Domains als `[.]` schreiben. Keine Leerzeilen verwenden. Als UTF-8 mit LF speichern. Ohne eigene Muster warnt die Prüfung und verwendet nur die allgemeinen Regeln. Private Werte weder einchecken noch in den Chat übernehmen.
