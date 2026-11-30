import subprocess                   #Damit kann das Python-Programm mit andere Programmen arbeiten und diese starten
import sys                          #Ermöglicht den Zugriff auf die aktuelle Python-Anwendung
from pathlib import Path            #ist ein Python-Modul zur Arbeit mit Dateipfaden

#speicherort der aktuellen Python-Datei ermitteln
project_folder = Path(__file__).parent              #path = dateipfade erstellen und bearbeiten

#Pfad zur Godot-Anwendung
godot_application = project_folder / "build" / "DesktopBuddy.exe"   #erstellt den vollständigen Pfad zur exportierten Godot-Anwendung im build-Ordner
#Pfad zur Aktivitätserkennung
keyboard_application = project_folder / "activity.py"

#starten
godot_process = subprocess.Popen([str(godot_application)])  #startet das angegebene Programm
keyboard_process = subprocess.Popen([sys.executable, str(keyboard_application)])  #startet die Aktivitätserkennung mit Python(Tastatureingabe)

#Auf das Beenden von Buddy warten
try:
    godot_process.wait()            #Wartet bis Buddy geschlossen wird
finally:
    keyboard_process.terminate()    #Beendet die Aktivitätserkennung

