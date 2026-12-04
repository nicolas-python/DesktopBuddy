import socket  #Ermöglicht die Kommunikation zwischen Programmen
import ctypes  #Ermöglicht den Zugriff auf Windows-Funktionen
import time    #Ermöglicht zeitgesteuerte Abfragen
from pynput import keyboard  #pynput = Python-Bibliothek zur globalen Erkennung und Steuerung von Tastatur- und Mausereignissen
                             #ermöglicht die globale Erkennung von Tastaturereignissen
from pynput import mouse    #Ermöglicht die globale Erkennung von Mausereignissen

#Verbindungsdaten
host = "127.0.0.1"  #Lokaler Computer (localhost)
port = 5000         #Port für die Kommunikation mit Godot
settings_port = 5001  #Port zum Empfangen der Einstellungen von Godot

#Socket erstellen
connection = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)       #socket.socket() = Erstellt eine Kommunikationsschnittstelle; AF_INET = Verwendet IPv4-Adressen; SOCK_DGRAM = Verwendet das UDP-Protokoll

#Socket zum Empfangen der Einstellungen erstellen
settings_connection = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
settings_connection.bind((host, settings_port)) #bind()=Legt fest, unter welcher Adresse und welchem Port Nachrichten empfangen werden
settings_connection.setblocking(False) #setblocking(False)= Verhindert das das Programm beim Warten auf eine Nachricht stehen bleibt

#Struktur für die letzte Benutzeraktivität unter Windows
class LastInputInfo(ctypes.Structure):      #ctypes.Structure = Ermöglicht die Verwendung von Windows-Datenstrukturen
    _fields_ = [                            #_fields_ = Definiert die enthaltenen Datenfelder
        ("cbSize", ctypes.c_uint),          #cbSize = Größe der Datenstruktur in Bytes              ;ctypes.c_uint = Positive Ganzzahl einschließlich 0 im C-Datentyp
        ("dwTime", ctypes.c_uint)           #dwTime = Zeitpunkt der letzten Benutzeraktivität       ; C-Datentyp = Datentyp wie z. B. int, float, bool,legt fest welche Art von Wert gespeichert wird
    ]

#Letzte Benutzeraktivität abfragen
def get_last_input_time():
    last_input_info = LastInputInfo()
    last_input_info.cbSize = ctypes.sizeof(last_input_info)         #ctypes.sizeof()= Ermittelt die Größe der Datenstruktur in Bytes; ctypes.windll	Ermöglicht den Zugriff auf Windows-Bibliotheken
                                     #user32 = Windows-Bibliothek für Benutzeroberflächen, Benutzereingaben
    query_successful = ctypes.windll.user32.GetLastInputInfo(ctypes.byref(last_input_info)) #ctypes.windll	Ermöglicht den Zugriff auf Windows-Bibliotheken
                                                                                            #GetLastInputInfo = Windows-Funktion zum Abfragen der letzten Benutzeraktivität
    if not query_successful:                                                                #ctypes.byref()= Übergibt die Speicheradresse des Objekts, damit Windows dessen Werte verändern kann
        raise RuntimeError("Benutzeraktivität konnte nicht abgefragt werden")

    return last_input_info.dwTime

#Aktivitätssignal an Godot senden
def send_activity(message):
    connection.sendto(message.encode("utf-8"), (host, port))            #sendto() = Sendet eine Nachricht an eine bestimmte Adresse und einen Port; b"activity" = Nachricht im Byte-Format
                                                                       #encode("utf-8") = Wandelt die Nachricht in das Byte-Format um
#Einstellungen von Godot empfangen
def receive_settings():
    global tired_duration, sleep_duration

    try:
        received_data, sender_address = settings_connection.recvfrom(1024)  #recvfrom() = Empfängt eine UDP-Nachricht und die Adresse des Absenders; 1024 = Maximale Anzahl der zu empfangenden Bytes
        received_message = received_data.decode("utf-8") #Wandelt die empfangenen Bytes in Text um

        if received_message.startswith("tired_duration:"):
            tired_duration = int(received_message.split(":")[1])
            print("Neue Inaktivitätsdauer bis müde:", tired_duration)

        elif received_message.startswith("sleep_duration:"):
            sleep_duration = int(received_message.split(":")[1])
            print("Neue Inaktivitätsdauer bis Schlaf:", sleep_duration)

    except BlockingIOError: #wird ausgelöst wenn keine Nachricht zum Empfangen vorhanden ist
        pass
    except ValueError: #Fängt ungültige numerische Werte ab
        pass

#Tastaturerkennung
pressed_keys = set()  #set() = Speichert die aktuell gedrückten Tasten

#Taste wird gedrückt
def on_key_press(key):              #key = Die von pynput übergebene Taste
    if key not in pressed_keys:
        pressed_keys.add(key)
        send_activity("keyboard_press")  #Sendet das Tastatursignal an Godot

#Taste wird losgelassen
def on_key_release(key):
    pressed_keys.discard(key)  #discard() = Entfernt einen Wert aus der Sammlung

#Mausklickerkennung
def on_mouse_click(mouse_position_x, mouse_position_y, mouse_button, pressed):  #alle werte übergeben sonst TypeError wegen pynput funktion
    if pressed:
        send_activity("mouse_click")

#Benutzeraktivität
previous_input_time = get_last_input_time()  #Speichert den Zeitpunkt der vorherigen Benutzeraktivität
last_activity_time = time.monotonic()        #time.monotonic() = Liefert einen fortlaufenden Zeitwert zur Messung von Zeitabständen
tired_duration = 900                         #Benötigte Inaktivität bis zur Müdigkeit in Sekunden (15min)
sleep_duration = 1800                        #Benötigte Inaktivität bis zum Schlafen in Sekunden (30min)
is_tired = False                             #Speichert ob Buddy gerade müde ist
is_sleeping = False                          #Speichert ob Buddy gerade schläft

#Tastaturzähler starten
keyboard_listener = keyboard.Listener(on_press=on_key_press, on_release=on_key_release)  #Verbindet Tastaturereingabe mit Funktionen
keyboard_listener.start()  #Start Tastaturerkennung

#Mauszähler starten
mouse_listener = mouse.Listener(on_click=on_mouse_click)
mouse_listener.start()

#Auf Benutzereingaben warten
while True:
    receive_settings()  # Überprüft ob neue Einstellungen von Godot empfangen wurden
    current_input_time = get_last_input_time()  #Aktuellen Zeitpunkt der letzten Benutzeraktivität abfragen

    if current_input_time != previous_input_time:
        previous_input_time = current_input_time  #Vorherigen Zeitpunkt aktualisieren
        last_activity_time = time.monotonic()      #Zeitpunkt der letzten erkannten Aktivität aktualisieren

        if is_tired:
            is_tired = False

        if is_sleeping:
            send_activity("wake_up")  #Aufwachsignal an Godot senden
            is_sleeping = False       #Schlafzustand zurücksetzen

        send_activity("activity")  #Sendet das Aktivitätssignal an Godot

    #Inaktivität überprüfen
    if not is_tired and not is_sleeping:
        if time.monotonic() - last_activity_time >= tired_duration:
            send_activity("tired")      #müdigkeitssignal an Godot senden
            is_tired = True

    if not is_sleeping:
        if time.monotonic() - last_activity_time >= sleep_duration:
            send_activity("sleep")  #Schlafsignal an Godot senden
            is_sleeping = True      #Schlafzustand speichern
            is_tired = False

    time.sleep(0.05)  #Wartet 0,05 Sekunden bis zur nächsten Abfrage