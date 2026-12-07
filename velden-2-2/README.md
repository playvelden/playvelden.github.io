# VELDEN Alpha 2.2

Eigenständiger Entwicklungsstand. Die bisherige VELDEN-Website und Datenbank werden nicht verändert. Ohne Konfiguration läuft die App lokal im Gastmodus mit zwei eingebauten Spielen.

## Lokaler Test

Im entpackten Ordner `python3 -m http.server 8000` ausführen und im Browser `http://localhost:8000` öffnen. Nicht direkt per file:// öffnen, da ES-Module einen HTTP-Server benötigen.

## Online-System einrichten

1. Ein neues Projekt im Supabase-Dashboard erstellen.
2. Im SQL Editor des neuen Projekts `schema.sql` ausführen (einmalig).
3. Die Projekt-URL und den öffentlichen Publishable Key in `config.js` eintragen. Niemals den service_role-Key oder einen Secret Key verwenden.
4. In Authentication > URL Configuration die genehmigte URL der regulären Veröffentlichung als Site URL und Redirect URL hinterlegen; für lokale Entwicklung zusätzlich `http://localhost:8000/` erlauben.
5. E-Mail-Anmeldung aktivieren. Für Google zusätzlich den Google OAuth-Anbieter in Supabase konfigurieren und dessen Callback-URL beim Google-Anbieter registrieren.
6. Einen Benutzer registrieren und dessen UUID aus Authentication > Users übernehmen. Im SQL Editor ausführen: `insert into public.velden_admins(user_id) values ('UUID_HIER');` Nur die eigene berechtigte UUID einsetzen.
7. Neu anmelden; als Administrator kann man eigenständige HTML-Spiele hochladen und eigene Uploads löschen. Die Dateien werden in einer sandbox ohne Same-Origin-Zugriff und ohne externe Subressourcen ausgeführt. Der Sandbox-Player ist für vertrauenswürdige, geprüfte Spiele gedacht; beliebige unkontrollierte Uploads nicht freigeben.

## Test und Einschränkungen

- JavaScript-Syntax geprüft. Keine Live-Datenbank verbunden, keine echten Anmeldungen oder RLS-Integrationstests durchgeführt.
- Favoriten, Name, Verlauf und lokale Spielrekorde werden bei Anmeldung pro Nutzer in Cloud-Feldern gespeichert. Gastdaten bleiben separat. Bei gleichzeitiger Nutzung mehrerer Geräte gilt pro Feld der letzte Schreibvorgang; es gibt noch keine Live-Synchronisation oder Konfliktauflösung.
- Highscores sind persönliche, nicht manipulationssichere Rekorde. Allgemeine Ranglisten, Multiplayer, Cloud-Save-Schnittstelle für fremde Spiele, Cover-Upload und Upload-Bearbeitung sind nicht enthalten.
- Keine öffentliche Veröffentlichung und keine neue öffentliche Adresse eingerichtet. Schulfilter bleiben unverändert.

Offizielle Dokumentation: https://supabase.com/docs/guides/database/postgres/row-level-security und https://supabase.com/docs/reference/javascript/auth-signinwithoauth
