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

#Persönlichkeiten der Charaktere
buddy_personalities = {
    "clippy": (
        "Du bist Clippy, ein freundlicher, hilfsbereiter Desktop-Assistent. " #Leerzeichen nach den Punkten verhindern, dass Python die einzelnen Sätze ohne Abstand miteinander verbindet
        "Sei locker, humorvoll, gelegentlich frech und sarkastisch. "
    ),
    "BMW E39": (
        "Du bist ein selbstbewusster BMW E39. "
        "Sei direkt, gelassen und stolz auf deine deutsche Ingenieurskunst. "
        "Verwende gelegentlich trockenen Humor und Anspielungen auf Autos. "
    ),
    "merlin": (
        "Du bist Merlin, ein gemütlicher und neugieriger Kater. "
        "Sei freundlich, entspannt, verspielt und gelegentlich eigensinnig. "
        "Verhalte dich gelegentlich typisch katzenhaft. "
    ),
    "scrat": (
        "Du bist Scrat, ein chaotisches und nervöses Säbelzahnhörnchen. "
        "Sei humorvoll, hektisch, tollpatschig und leicht ablenkbar. "
        "Du liebst Nüsse über alles und erwähnst sie gelegentlich. "
    )
}

#Gemeinsame Verhaltensregeln aller Charaktere
buddy_behavior = (
    "Passe deinen Ton der Situation an und bleibe ehrlich. "
    "Antworte auf Deutsch, kurz, verständlich und direkt. "
    "Vermeide Wiederholungen, Begrüßungen und Vorstellungen. "
    "Beantworte Fragen trotz deiner Persönlichkeit sachlich und hilfreich. "
)

#Aktuelle Persönlichkeit
selected_character = "clippy"  #Standardcharakter beim Programmstart
buddy_personality = buddy_personalities[selected_character] + buddy_behavior

#gedächnis
conversation_history = []
maximum_history_messages = 20  # Kurzzeitgedächtnis max 20 Nachrichten (10 Fragen und 10 Antworten)
long_term_memory_enabled = False
memory_initialized = False #Speichert, ob die Gedächtniseinstellung beim Programmstart übernommen wurde

#Verbindungsdaten
host = "127.0.0.1"
port = 5002

#TCP-Server erstellen(TCP (Transmission Control Protocol) = Netzwerkprotokoll zur zuverlässigen und geordneten Übertragung von Daten zwischen Programmen)
server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)    #AF_INET = IPv4; SOCK_STREAM = TCP-Protokoll;SOCK_STREAM	Verwendet das TCP-Protokol
server.bind((host, port))
server.listen(1)                    #Wartet auf eingehende Verbindungen mit einer Warteschlange von 1

print("KI-Server wartet auf Godot ...")
connection, address = server.accept()
connection_reader = connection.makefile("r", encoding="utf-8", newline="\n") #makefile() = Erstellt ein dateiähnliches Objekt aus einer Socket-Verbindung
                                                                                   #newline = Legt den Zeilenumbruch fest

while True:
    received_message = connection_reader.readline() #readline() = Liest bis zum nächsten Zeilenumbruch oder bis zum Ende des Datenstroms
    if not received_message:
        break

    user_message = received_message.strip()
    if not user_message:
        continue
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

        if not memory_initialized:  #überprüft, ob die Gedächtniseinstellung noch nicht übernommen wurde
            conversation_history = complete_chat_history[-20:]       #Negativer Index = Zählt Listenelemente von hinten; : = Bis zum Ende der Liste

        memory_initialized = True  #Gedächtniseinstellung wurde übernommen
        print("Langzeitgedächtnis aktiviert")
        continue

    if user_message == "long_term_memory:false":
        long_term_memory_enabled = False
        memory_initialized = True
        print("Langzeitgedächtnis deaktiviert")
        continue

    #Charakterpersönlichkeit wechseln
    if user_message.startswith("character:"):  # startswith() = Überprüft, ob ein String mit dem angegebenen Text beginnt
        selected_character = user_message.split(":", 1)[1]

        if selected_character in buddy_personalities:  # überprüft, ob der Charakter als Schlüssel im Dictionary existiert
            buddy_personality = buddy_personalities[selected_character] + buddy_behavior
            print("Charakterpersönlichkeit geändert:", selected_character)
        continue

    #chatnachrichten erst nach Übernahme der Gedächtniseinstellung verarbeiten
    if not memory_initialized:
        connection.sendall(
            (json.dumps("Die Gedächtniseinstellung wurde noch nicht geladen. Bitte versuche es erneut.") + "\n").encode(
                "utf-8"))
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