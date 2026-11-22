# Nginx mit Ansible bereitstellen

Ich wollte einen kleinen Webserver auf Ubuntu so einrichten, dass ich denselben Stand auf einer weiteren VM mit einem Playbook herstellen kann. Dazu habe ich Nginx zunächst von Hand installiert, den Dienst geprüft und eine eigene Startseite hinterlegt. Anschließend habe ich die drei Schritte mit Ansible automatisiert.

## Wie das Playbook arbeitet

Mein Pop!_OS-Host dient als Steuerrechner. Von dort verbindet sich Ansible per SSH mit der Ubuntu-VM. Das Inventar legt fest, welche Rechner zur Gruppe `linux` gehören. Das Playbook verwendet auf dem Zielrechner `become: true`, weil die Paketinstallation, die Datei unter `/var/www/html` und die Dienstverwaltung erhöhte Rechte benötigen.

| Aufgabe | Gewünschter Zustand |
| --- | --- |
| Nginx installieren | Das Paket ist installiert. |
| Startseite kopieren | `/var/www/html/index.html` entspricht der lokalen Vorlage. Die Datei gehört `root:root` und hat den Modus `0644`. |
| Dienst verwalten | Nginx läuft und startet beim Booten. |

Im Repository liegen das [Playbook](../examples/ansible-webserver/webserver.yml), die [HTML-Startseite](../examples/ansible-webserver/index.html) und das [Beispielinventar](../examples/ansible-webserver/inventory.example.ini).

## Auf einer Test-VM ausführen

Auf dem Steuerrechner muss Ansible installiert sein. Auf der Ubuntu-Test-VM werden SSH-Zugriff, Python 3.12 und ein Konto mit sudo-Rechten benötigt. Das Playbook ersetzt die Standard-Startseite unter `/var/www/html/index.html`. Veraltete Paketlisten vorher auf der VM mit `sudo apt update` aktualisieren.

Vom Repository-Stamm aus:

```bash
cd examples/ansible-webserver
cp inventory.example.ini inventory.ini
```

In `inventory.ini` die Platzhalter für IP-Adresse und SSH-Benutzer durch die Werte der Test-VM ersetzen. Danach Inventar, Ansible-Verbindung und Playbook prüfen:

```bash
ansible-inventory -i inventory.ini --graph
ansible -i inventory.ini linux -m ansible.builtin.ping
ansible-playbook -i inventory.ini webserver.yml --syntax-check
```

Im Inventar sollte unter `linux` nur der erwartete Zielhost stehen. Die Rückmeldung `pong` zeigt, dass Ansible sich anmelden und ein Python-Modul auf der VM ausführen kann.

```bash
ansible-playbook -i inventory.ini webserver.yml --ask-become-pass
curl -fsS --max-time 5 'http://<VM-IP>/'
ansible-playbook -i inventory.ini webserver.yml --ask-become-pass
```

Auch im `curl`-Aufruf `<VM-IP>` ersetzen. Die Antwort sollte den Absatz „Diese Seite wird mit Ansible verwaltet.“ enthalten. Bei SSH-Anmeldung mit Passwort zusätzlich `--ask-pass` für die Ansible-Verbindungsprüfung und die Playbook-Läufe verwenden. Bei passwortlosem sudo entfällt `--ask-become-pass`.

## Was ich geprüft habe

Ich habe das Playbook mit `ansible-core 2.21.5` auf einer frisch installierten VM mit Ubuntu Server 24.04.4 getestet. Vor der ersten SSH-Anmeldung habe ich den Fingerabdruck des SSH-Hostschlüssels mit der Ausgabe an der VM-Konsole verglichen.

Vor dem ersten Lauf bestätigte `dpkg -s nginx`, dass Nginx noch fehlte. Ansible installierte das Paket und kopierte die Startseite. Die Installation des Ubuntu-Pakets startete Nginx und aktivierte den Autostart bereits. Deshalb meldete die Dienstaufgabe `ok`. Der HTTP-Aufruf mit `curl` lieferte die erwartete Seite.

```text
Erster Lauf:  ok=4 changed=2 unreachable=0 failed=0
Zweiter Lauf: ok=4 changed=0 unreachable=0 failed=0
```

Die vier erfolgreichen Schritte umfassen das automatische Erfassen von Systeminformationen und die drei Aufgaben im Playbook. Beim zweiten Lauf entsprach die VM bereits dem gewünschten Zustand. Deshalb musste Ansible nichts ändern. Dieses Verhalten wird als Idempotenz bezeichnet.

Auf der bestehenden Ubuntu-VM habe ich zusätzlich geprüft, wie das Playbook auf Änderungen reagiert:

| Prüfung | Vorgehen und Ergebnis |
| --- | --- |
| Veränderte Startseite | Zu Beginn zeigte `sha256sum` für die lokale Vorlage und die Datei auf der VM dieselbe Prüfsumme. Danach änderte ich den Absatz direkt auf der VM und prüfte die Änderung mit `curl`. Nach dem Playbook-Lauf lieferte der Server wieder die hinterlegte Vorlage. |
| Gestoppter Dienst | Nach `sudo systemctl stop nginx` meldete `systemctl is-active nginx` den Zustand `inactive`. Der nächste Playbook-Lauf startete Nginx und die Seite war wieder erreichbar. |
| Deaktivierter Autostart | Nach `sudo systemctl disable nginx` lief der Dienst weiter, der Autostart war deaktiviert. Nach dem Playbook-Lauf meldeten `systemctl is-enabled nginx` und `systemctl is-active nginx` wieder `enabled` und `active`. |
| Neustart der VM | Direkt nach dem Neustart meldete `systemctl is-active nginx` bereits `active`. Die Startseite war per `curl` erreichbar. Beides prüfte ich vor einem weiteren Playbook-Lauf, weil dieser Nginx selbst hätte starten und damit das Ergebnis des Autostart-Tests verdecken können. |

## Grenzen des Aufbaus

Nginx verwendet seine Standardkonfiguration und liefert die Seite im Lab über unverschlüsseltes HTTP aus. Die HTTP-Prüfung führe ich separat mit `curl` durch. Ansible überwacht den Server nicht dauerhaft. Abweichungen, die das Playbook korrigiert, bleiben bis zum nächsten Lauf bestehen. Das Playbook nutzt `apt` und wurde nur mit Ubuntu Server 24.04.4 getestet.

## Einsatz von KI

Ich habe einen KI-Assistenten für Erklärungen zu Ansible, die Planung der Prüfschritte und die Aufbereitung der Dokumentation genutzt. Die Einrichtung und die dokumentierten Tests habe ich selbst durchgeführt.
