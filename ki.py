import requests                     #Ermöglicht das Senden und Empfangen von HTTP-Anfragen

api_url = "https://api.kilo.ai/api/gateway/chat/completions"

headers = {
    "Authorization": "Bearer anonymous",     #Bearer = Standardisiertes HTTP-Authentifizierungsverfahren mittels Token; anonymous = Anonymer Zugang ohne persönlichen API-Schlüssel
    "Content-Type": "application/json"
}

request_data = {
    "model": "kilo-auto/free",
    "messages": [
        {
            "role": "user",
            "content": "Hallo, kannst du mich verstehen?"
        }
    ]
}

response = requests.post(
    api_url,
    headers=headers,
    json=request_data,
    timeout=30
)

print(response.status_code)
print(response.json())