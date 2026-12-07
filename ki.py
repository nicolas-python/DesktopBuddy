#.env-Datei(Environment-Datei) ist eine einfache Textdatei in der Konfigurationswerte und vertrauliche Zugangsdaten außerhalb des eigentlichen Programmcodes gespeichert werden
from dotenv import load_dotenv      #Ermöglicht das Einlesen der .env-Datei(Environment-Datei)
import os                           #Ermöglicht den Zugriff auf Umgebungsvariablen
import requests                     #Ermöglicht das Senden und Empfangen von HTTP-Anfragen

#API-Schlüssel laden
load_dotenv()                       #Lädt die Werte der .env-Datei in die Umgebungsvariablen
api_key = os.getenv("OPENROUTER_API_KEY") #Liest den API-Schlüssel aus den Umgebungsvariablen

if api_key:
    print("API-Schlüssel erfolgreich geladen")
else:
    print("API-Schlüssel nicht gefunden")