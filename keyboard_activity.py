import socket  #Ermöglicht die Kommunikation zwischen Programmen

#Verbindungsdaten
host = "127.0.0.1"  #Lokaler Computer (localhost)
port = 5000         #Port für die Kommunikation mit Godot

#Socket erstellen
connection = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)       #socket.socket() = Erstellt eine Kommunikationsschnittstelle; AF_INET = Verwendet IPv4-Adressen; SOCK_DGRAM = Verwendet das UDP-Protokoll

#Aktivitätssignal an Godot senden
def send_activity():
    connection.sendto(b"activity", (host, port))            #sendto() = Sendet eine Nachricht an eine bestimmte Adresse und einen Port; b"activity" = Nachricht im Byte-Format

#Tastatureingaben zum Testen
while True:
    input("Drücke Enter: ")  #Wartet auf eine Eingabe im Python-Terminal
    send_activity()         #Sendet das Aktivitätssignal an Godot