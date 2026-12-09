<p align="center">
  <img src="docs/images/logo.png" width="96" alt="Blinders-Symbol">
</p>

<h1 align="center">Blinders</h1>

<p align="center">
  <b>Nur das Fenster, in dem du arbeitest, bleibt hell.</b><br>
  Eine kleine Mac-App für den Fokus. Das vordere Fenster bleibt hell. Der Rest wird dunkel.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14 oder neuer">
  <img src="https://img.shields.io/badge/version-0.1.2-FFB020" alt="Version 0.1.2">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT-Lizenz">
  <img src="https://img.shields.io/badge/size-~1%20MB-lightgrey" alt="etwa 1 MB">
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.es.md">Español</a> ·
  <b>Deutsch</b> ·
  <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <img src="docs/images/settings-de.png" width="640" alt="Blinders-Einstellungen">
</p>

## Warum

Wie Scheuklappen beim Rennpferd: Das Fenster, das du benutzt, bleibt hell, der Rest des Schreibtischs wird ruhig. Andere Fenster und der Schreibtisch bleiben da. Sie sind nur abgedunkelt. Kein Konto, keine Telemetrie.

## Funktionen

- **Fokus-Dimmung.** Das vordere Fenster bleibt hell. Andere Fenster und der Schreibtisch werden auf jedem Display dunkler. Die Abdunklung nimmt keine Klicks an.
- **Menüleiste und Dock bleiben hell.** Die Abdunklung liegt auf normaler Fensterebene, darum bleiben Menüleiste und Dock darüber.
- **Dunkelheit** von 10% bis 90%. Standard ist 50%. Beim nächsten Start wird ein gespeicherter Wert auf ein Vielfaches von 10 abgerundet.
- **Pause** für 10 Minuten oder 1 Stunde. Die Anzeige rundet die Restzeit auf die nächste Minute auf und zeigt mindestens 1 Minute. Beenden vergisst die Pause. **Fortsetzen** beendet sie früher.
- **Beim Anmelden öffnen,** nachdem die App in `/Applications` liegt. Die App prüft den Ordner nicht. Lehnt macOS das Anmeldeobjekt ab, zeigt die App-Seite den Fehler.
- **Menüleiste und Dock.** Jedes lässt sich ein- oder ausblenden. Eines bleibt sichtbar. Waren beide aus gespeichert, gehen beide wieder an.
- **Ein Klick auf den Schreibtisch** nimmt die Abdunklung weg. Das ist der Finder ohne Fenster. Ein Finder-Fenster bleibt hell wie jedes andere. Ein neues Fenster holt die Abdunklung zurück.
- **Hat eine vordere App außer dem Finder kein Fenster,** wird jedes Display dunkler, damit eine Hintergrund-App nicht als das genutzte Fenster gilt.
- **Großes vorderes Fenster.** Deckt es mehr als 90% der Fläche eines Displays, bleibt dieses Display hell. Die anderen bleiben gedimmt. Treffen zwei Displays zu, bleibt nur das erste hell, das Blinders sieht.
- **Bedienungshilfen.** Ohne Freigabe bleibt alles hell. Bildschirmaufnahme wird nicht benutzt. Ist die Freigabe beim Start aus, öffnen sich die Einstellungen.
- **Eine laufende Kopie.** Blinders noch einmal öffnen zeigt die Einstellungen der Kopie, die schon läuft.

## Download

1. Lade `Blinders-0.1.2.zip` unter [Releases](../../releases) herunter.
2. Entpacke die Datei und lege `Blinders.app` nach `/Applications`.
3. Klicke die App mit der rechten Maustaste an und wähle **Öffnen**, dann noch einmal **Öffnen**. Sie ist noch nicht notarisiert, deshalb braucht der erste Start diesen Extra-Klick.
4. Öffne **Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen** und schalte Blinders ein. Wenn der Schalter schon an ist und nichts dunkler wird, schalte ihn aus und wieder ein.

Das Dock-Symbol ist ein Fenster, halb hell und halb dunkel. Ein Klick auf das Dock-Symbol oder auf **B** in der Menüleiste öffnet die Einstellungen.

## Bauen

Swift-Tools 5.9 und macOS 14 oder neuer.

```bash
./scripts/bundle.sh
open build/Blinders.app
```

`scripts/bundle.sh` baut ein Release, packt `build/Blinders.app` mit `Info.plist` und `Resources/AppIcon.icns` und signiert es ad hoc als `com.joonit.blinders`. Das Skript liest keine Umgebungsvariablen.

Ein neuer Build ändert die Signatur. Bedienungshilfen müssen danach aus- und wieder eingeschaltet werden.

```bash
swift test
swift run Blinders --self-check
```

`swift test` prüft die Dimmregeln, ohne ein Fenster zu öffnen. `--self-check` prüft, wie eine vordere App zur Abdunklung wird, und beendet sich. Es fragt nicht nach Bedienungshilfen.

Quellübersicht: [docs/structure.md](docs/structure.md).

## Lizenz

[MIT](LICENSE) © 2026 Joonit
