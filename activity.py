import socket  #Ermöglicht die Kommunikation zwischen Programmen
import ctypes  #Ermöglicht den Zugriff auf Windows-Funktionen
import time    #Ermöglicht zeitgesteuerte Abfragen

#Verbindungsdaten
host = "127.0.0.1"  #Lokaler Computer (localhost)
port = 5000         #Port für die Kommunikation mit Godot

#Socket erstellen
connection = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)       #socket.socket() = Erstellt eine Kommunikationsschnittstelle; AF_INET = Verwendet IPv4-Adressen; SOCK_DGRAM = Verwendet das UDP-Protokoll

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

#Benutzeraktivität
previous_input_time = get_last_input_time()  #Speichert den Zeitpunkt der vorherigen Benutzeraktivität
last_activity_time = time.monotonic()        #time.monotonic() = Liefert einen fortlaufenden Zeitwert zur Messung von Zeitabständen
tired_duration = 900                         #Benötigte Inaktivität bis zur Müdigkeit in Sekunden (15min)
sleep_duration = 1800                        #Benötigte Inaktivität bis zum Schlafen in Sekunden (30min)
is_tired = False                             #Speichert ob Buddy gerade müde ist
is_sleeping = False                          #Speichert ob Buddy gerade schläft

#Auf Benutzereingaben warten
while True:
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