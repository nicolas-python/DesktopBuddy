import requests                     #Ermöglicht das Senden und Empfangen von HTTP-Anfragen

api_url = "https://api.kilo.ai/api/gateway/chat/completions"

headers = {
    "Authorization": "Bearer anonymous",     #Bearer = Standardisiertes HTTP-Authentifizierungsverfahren mittels Token; anonymous = Anonymer Zugang ohne persönlichen API-Schlüssel
    "Content-Type": "application/json"
}

while True:
    #Benutzereingabe
    user_message = input("Du: ")

    if user_message.lower() == "exit":
        break

    request_data = {
        "model": "kilo-auto/free",
        "messages": [
            {
                "role": "user",
                "content": user_message  #Übergibt die Benutzereingabe als Nachricht an die KI
            }
        ]
    }

    #HTTP-Anfrage senden
    response = requests.post(
        api_url,
        headers=headers,
        json=request_data,
        timeout=30
    )

    request_data = {
        "model": "kilo-auto/free",
        "messages": [
            {
                "role": "user",
                "content": "Hallo, kannst du mich verstehen?"
            }
        ]
    }

    #KI-Antwort auslesen
    response_data = response.json()     #response = Enthält die empfangene HTTP-Antwort,.json() = Wandelt den JSON-Inhalt der HTTP-Antwort in eine Python-Datenstruktur um
    answer = response_data["choices"][0]["message"]["content"]   #choices = Liste der generierten Antworten; message = Vollständige Nachricht der KI; content = Eigentlicher Antworttext der KI

    print("Buddy:", answer)