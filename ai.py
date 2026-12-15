import requests                     #Ermöglicht das Senden und Empfangen von HTTP-Anfragen
import socket                       #Ermöglicht die Kommunikation zwischen Programmen
import json                         #Ermöglicht das Umwandeln von Daten in das JSON-Format
import sys                          #Ermöglicht den Zugriff auf systemspezifische Funktionen
from pathlib import Path            #Ermöglicht das Erstellen und Bearbeiten von Dateipfaden
import os                           #Ermöglicht den Zugriff auf Funktionen des Betriebssystems

#Speicherort des Gesprächsverlaufs
data_folder = Path(os.environ["LOCALAPPDATA"]) / "DesktopBuddy"    #os.environ["LOCALAPPDATA"]=pfad des ordners
chat_history_file = data_folder / "chat_history.json"              #/"chat_history.json" = Ergänzt den Pfad um den Dateinamen

#Überprüfen, ob der Speicherordner existiert/erstellen
if data_folder.exists():            #exists() = Überprüft, ob der angegebene Pfad existiert
    print("Speicherordner existiert bereits")
else:                               #Wird ausgeführt, wenn die Bedingung nicht erfüllt ist
    data_folder.mkdir()             #mkdir() = Erstellt den Ordner (Make Directory)
    print("Speicherordner wurde erstellt")

#Überprüfen, ob die JSON-Datei existiert/erstellen
if chat_history_file.exists():
    with open(chat_history_file, "r", encoding="utf-8") as file:
        complete_chat_history = json.load(file)
    print("Gesprächsverlauf wurde geladen")
else:
    complete_chat_history = []
    with open(chat_history_file, "w", encoding="utf-8") as file:    #encoding  =Zeichenkodierung(UTF-8=Deutsche Umlaute,Sonderzeichen,Emojis)
        json.dump(complete_chat_history, file)          #json.dump()  =wandelt Python-Daten in das JSON-Format um und schreibt sie direkt in eine geöffnete Datei
    print("Gesprächsverlauf wurde erstellt")

api_url = "https://api.kilo.ai/api/gateway/chat/completions"
#Zeichencodierung der Konsolenausgabe,Verwendet UTF-8 und ersetzt nicht darstellbare Zeichen, um Abstürze zu verhindern
sys.stdout.reconfigure(encoding="utf-8", errors="replace")  #reconfigure() = Verändert die Einstellungen der Standardausgabe
                                                            #encoding = Legt die Zeichencodierung fest
                                                            #errors="replace" = Ersetzt nicht codierbare Zeichen, um Abstürze zu verhindern

headers = {
    "Authorization": "Bearer anonymous",     #Bearer = Standardisiertes HTTP-Authentifizierungsverfahren mittels Token; anonymous = Anonymer Zugang ohne persönlichen API-Schlüssel
    "Content-Type": "application/json"
}

#persönlichkeit von Buddy nur 1 mal bei Programmstart erstellen
buddy_personality = (
    "Du bist Clippy, ein freundlicher, hilfsbereiter Desktop-Assistent. "   #Leerzeichen nach den Punkten verhindern, dass Python die einzelnen Sätze ohne Abstand miteinander verbindet
    "Sei locker, humorvoll, gelegentlich frech und sarkastisch. "
    "Passe deinen Ton der Situation an und bleibe ehrlich. "
    "Antworte auf Deutsch, kurz, verständlich und direkt. "
    "Vermeide Wiederholungen, Begrüßungen und Vorstellungen. "
)

#gedächnis
conversation_history = []
maximum_history_messages = 20  # Kurzzeitgedächtnis max 20 Nachrichten (10 Fragen und 10 Antworten)
conversation_history = complete_chat_history[-maximum_history_messages:]  #Lädt die letzten 20 gespeicherten Nachrichten in das Kurzzeitgedächtnis
long_term_memory_enabled = True

#Verbindungsdaten
host = "127.0.0.1"
port = 5002

#TCP-Server erstellen(TCP (Transmission Control Protocol) = Netzwerkprotokoll zur zuverlässigen und geordneten Übertragung von Daten zwischen Programmen)
server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)    #AF_INET = IPv4; SOCK_STREAM = TCP-Protokoll;SOCK_STREAM	Verwendet das TCP-Protokol
server.bind((host, port))
server.listen(1)                    #Wartet auf eingehende Verbindungen mit einer Warteschlange von 1

print("KI-Server wartet auf Godot ...")
connection, address = server.accept()


while True:
    user_message = connection.recv(4096).decode("utf-8").strip()    #recv(4096)=Empfängt bis zu 4096 Bytes(Diese Größe wird häufig als Empfangspuffer verwendet);decode("utf-8")=Wandelt empfangene Bytes in Text um

    if not user_message:
        break
    print("Du:", user_message)

    # Gesprächsverlauf löschen
    if user_message == "clear_chat_history":
        conversation_history.clear()  # Kurzzeitgedächtnis
        complete_chat_history.clear()  # Vollständiger Gesprächsverlauf/Langzeitgedächtnis

        with open(chat_history_file, "w", encoding="utf-8") as file:
            json.dump(complete_chat_history, file)

        print("Kurzzeitgedächtnis:", conversation_history)
        print("Langzeitgedächtnis:", complete_chat_history)
        print("Gesprächsverlauf wurde gelöscht")

        connection.sendall(
            (json.dumps("chat_history_cleared") + "\n").encode("utf-8"))  #Sendet die Bestätigung über TCP an Godot

        continue  # Beginnt den nächsten Schleifendurchlauf

    #langzeitgedächtnis aktivieren/deaktivieren
    if user_message == "long_term_memory:true":
        long_term_memory_enabled = True
        print("Langzeitgedächtnis aktiviert")
        continue

    if user_message == "long_term_memory:false":
        long_term_memory_enabled = False
        print("Langzeitgedächtnis deaktiviert")
        continue

    conversation_history.append({
        "role": "user",
        "content": user_message             #Übergibt die Benutzereingabe als Nachricht an die KI
    })

    request_data = {
        "model": "kilo-auto/free",
        "messages": [
                        {
                            "role": "system",
                            "content": buddy_personality
                        }
                    ] + conversation_history
        # Fügt den bisherigen Gesprächsverlauf einschließlich der aktuellen Benutzernachricht hinzu
    }

    #HTTP-Anfrage senden
    try:
        response = requests.post(
            api_url,
            headers=headers,
            json=request_data,
            timeout=60
        )
        response.raise_for_status()  #Löst bei einem HTTP-Fehler eine Ausnahme aus

        #KI-Antwort auslesen
        response_data = response.json()     #response = Enthält die empfangene HTTP-Antwort,.json() = Wandelt den JSON-Inhalt der HTTP-Antwort in eine Python-Datenstruktur um
        answer = response_data["choices"][0]["message"]["content"]   #choices = Liste der generierten Antworten; message = Vollständige Nachricht der KI; content = Eigentlicher Antworttext der KI

        #KI-Antwort im Kurzzeitgedächtnis speichern
        conversation_history.append({
            "role": "assistant",
            "content": answer
        })

        conversation_history = conversation_history[-maximum_history_messages:]  #behält nur die letzten 20 Nachrichten

        #frage und Antwort speichern (Langzeitgedächtnis)
        if long_term_memory_enabled:
            complete_chat_history.append({
                "role": "user",
                "content": user_message
            })

            complete_chat_history.append({
                "role": "assistant",
                "content": answer
            })

            #Gesprächsverlauf dauerhaft in der JSON-Datei speichern
            with open(chat_history_file, "w", encoding="utf-8") as file:
                json.dump(complete_chat_history, file, ensure_ascii=False, indent=4)    #ensure_ascii=False = Erhält Umlaute und Sonderzeichen
                                                                                        #indent=4 = Rückt die JSON-Daten mit 4 Leerzeichen ein

    #Fehler bei der HTTP-Anfrage
    except requests.exceptions.RequestException:
        conversation_history.pop()  # Entfernt die fehlgeschlagene Benutzernachricht
        answer = "Die Verbindung zur KI ist fehlgeschlagen. Bitte versuche es erneut"


    #fehler beim Auslesen der Antwort ab
    except (KeyError, IndexError, ValueError, TypeError):
        conversation_history.pop()  # Entfernt die fehlgeschlagene Benutzernachricht
        answer = "Die Antwort der KI konnte nicht verarbeitet werden"

    #Antwort oder Fehlermeldung an Godot senden
    connection.sendall((json.dumps(answer) + "\n").encode("utf-8"))
    print("Antwort an Godot gesendet", flush=True)
    print("Buddy:", answer)