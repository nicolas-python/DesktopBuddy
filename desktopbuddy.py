import subprocess                   #Damit kann das Python-Programm mit andere Programmen arbeiten und diese starten
import sys                          #Ermöglicht den Zugriff auf die aktuelle Python-Anwendung
from pathlib import Path            #ist ein Python-Modul zur Arbeit mit Dateipfaden
import time                         #Ermöglicht zeitgesteuerte Wartezeiten



#speicherort der aktuellen Python-Datei ermitteln
if getattr(sys, "frozen", False):           #getattr() = Liest ein Attribut eines Objekts aus und verwendet einen Standardwert, falls dieses Attribut nicht existiert;sys.frozen = Wird von PyInstaller gesetzt, wenn das Programm als verpackte EXE ausgeführt wird
    project_folder = Path(sys.executable).parent    #sys.executable = Enthält den Pfad zur ausgeführten EXE beziehungsweise zum Python-Interpreter
else:
    project_folder = Path(__file__).parent              #path = dateipfade erstellen und bearbeiten

#Pfad zur Godot-Anwendung
godot_application = project_folder / "build" / "DesktopBuddy.exe"   #erstellt den vollständigen Pfad zur exportierten Godot-Anwendung im build-Ordner
#Pfad zur Aktivitätserkennung
keyboard_application = project_folder / "dist" / "activity.exe"
#Pfad zur KI-Anwendung
ai_application = project_folder / "dist" / "ai.exe"

#starten                                                #sys.executable = Gibt den vollständigen Dateipfad des aktuell verwendeten Python-Interpreters zurück
ai_process = subprocess.Popen([str(ai_application)], creationflags=subprocess.CREATE_NO_WINDOW)    #subprocess.Popen() = Startet ein Programm als eigenständigen Prozess, ohne auf dessen Beendigung zu warten; creationflags=subprocess.CREATE_NO_WINDOW = Startet einen Windows-Konsolenprozess ohne sichtbares Konsolenfenster
time.sleep(1)       #Wartet 1 Sekunde auf den Start des KI-Servers
godot_process = subprocess.Popen([str(godot_application)], creationflags=subprocess.CREATE_NO_WINDOW)  #startet das angegebene Programm
keyboard_process = subprocess.Popen([str(keyboard_application)], creationflags=subprocess.CREATE_NO_WINDOW)  #startet die Aktivitätserkennung als eigenständige EXE(Tastenerkennung)

#Auf das Beenden von Buddy warten
try:
    godot_process.wait()            #Wartet bis Buddy geschlossen wird
finally:
    subprocess.run(["taskkill", "/PID", str(keyboard_process.pid), "/T", "/F"], creationflags=subprocess.CREATE_NO_WINDOW)    #Beendet die Aktivitätserkennung einschließlich ihrer untergeordneten Prozesse
    subprocess.run(["taskkill", "/PID", str(ai_process.pid), "/T", "/F"], creationflags=subprocess.CREATE_NO_WINDOW)
    #subprocess.run() = Führt einen Befehl aus und wartet auf dessen Beendigung;/PID = Gibt an, welcher Prozess anhand seiner Prozess-ID beendet werden soll;/T = Beendet auch die untergeordneten Prozesse
    #taskkill = Windows-Befehl zum Beenden von Prozessen;keyboard_process.pid = Prozess-ID unserer gestarteten Aktivitätserkennung;/F = Erzwingt das Beenden der Prozesse
