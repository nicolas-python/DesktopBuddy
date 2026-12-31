# DesktopBuddy
Ein interaktiver Desktop-Begleiter, der langfristig als animierter 3D-Charakter auf dem Windows-Desktop erscheint

## Projektbeschreibung
DesktopBuddy ist eine mit Godot Engine und GDScript entwickelte Desktop-Anwendung. 
Das Programm stellt einen animierten Charakter dar, der unabhängig von anderen Fenstern auf dem Desktop angezeigt wird.
Der Charakter kann individuell angepasst und über verschiedene Funktionen gesteuert werden. 
Dazu gehören unter anderem Animationen, ein Aktivitätszähler und eine Sprechblase. 
Das Projekt wird kontinuierlich weiterentwickelt und soll langfristig um zusätzliche Interaktionsmöglichkeiten und eine KI-Integration erweitert werden.

## Funktionen

**Desktop-Charakter**
- Anzeige eines animierten Charakters auf dem Desktop
- Transparentes und rahmenloses Fenster
- Anzeige über anderen Fenstern (Always on Top)
- Verschieben des Charakters auf dem Desktop
- Unterstützung eigener Charaktere

**Animationen**
- Verschiedene Charakterzustände
- Idle-Animation(normal)
- Blink-Animation
- Reaktionen und weitere Animationen
- Zustandsabhängige Darstellung des Charakters

**Aktivitätszähler**
- Anzeige eines Aktivitätszählers
- Anpassung des Hintergrunds
- Individuelle Darstellung für eigene Charaktere
- Bearbeitungsmodus zur Anpassung und Positionierung

**Sprechblase**
- Anzeige einer Sprechblase
- Texteingabe über ein Eingabefeld
- Verschieben der Sprechblase im Bearbeitungsmodus

**Einstellungen und Anpassungen**
- Auswahl verschiedener Charaktere
- Unterstützung eigener Charaktere
- Speicherung individueller Einstellungen
- Automatischer Programmstart mit Windows

## Technologien

- Godot Engine 4.7.2
- GDScript
- Python (für unterstützende Entwicklungsfunktionen, sofern verwendet)
- OpenRouter API (geplante KI-Integration)

## Installation

- Repository herunterladen oder klonen
- Godot Engine 4.7.2 installieren
- Projekt in Godot öffnen
- Projekt starten oder eine ausführbare Windows-Version erstellen

## Verwendung

Nach dem Start wird der DesktopBuddy als transparenter Desktop-Charakter angezeigt.
Der Charakter kann auf dem Desktop verschoben werden. 
Über die verfügbaren Einstellungen lassen sich Charaktere auswählen und verschiedene Darstellungsoptionen anpassen.
Der Aktivitätszähler und die Sprechblase bieten zusätzliche Möglichkeiten zur Interaktion und Personalisierung.

## Projektstruktur

Das Projekt ist in Godot-Szenen, GDScript-Dateien und Ressourcen aufgeteilt.
Die Szenen definieren den Aufbau der Benutzeroberfläche und des Charakters. 
Die GDScript-Dateien übernehmen die Steuerung der Animationen, Fensterinteraktionen, Einstellungen und weiteren Funktionen.
Grafiken und andere Ressourcen werden getrennt von der Programmsteuerung verwaltet.

## Einstellungen und Speicherung

DesktopBuddy speichert individuelle Charaktereinstellungen und Darstellungsoptionen.
Dazu gehören unter anderem:
 - Ausgewählter Charakter
 - Position des Aktivitätszählers
 - Hintergrundfarbe des Aktivitätszählers
 - Position der Sprechblase
 - Weitere individuelle Charaktereinstellungen

