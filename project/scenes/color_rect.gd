#GDScript sprache
extends Sprite2D		#Verwendet paperclip_buddy.png als Grundlage für das Script

#zustände von Buddy
enum BuddyState{		#enum = erstellt eine Auflistung verschiedener Werte
	IDLE,
	BLINKING,
	HAPPY,
	THINKING,
	TIRED,
	SLEEPING,
	WAKINGUP,
	REACTING
}
#speichert den aktuellen Zustand von Buddy
var current_state: BuddyState = BuddyState.IDLE

#blinzeln timer
var blink_timer: float = 0.0	#vergangene Zeit seit dem letzten Timer-Start
var next_blink_time: float = 0.0	#zufällig festgelegte Zeit bis zum nächsten Blinzeln
var blink_duration: float = 0.2    #Dauer des Blinzelns sekunden

#Kommunikation mit Python für tastatureingaben
var activity_receiver: PacketPeerUDP = PacketPeerUDP.new()  #PacketPeerUDP = Godot-Klasse zum Senden und Empfangen von UDP-Nachrichten
var activity_port: int = 5000								#PacketPeerUDP.new() = Erstellt einen neuen UDP-Empfänger
#Kommunikation mit Python für Einstellungen
var settings_sender: PacketPeerUDP = PacketPeerUDP.new() #Erstellt eine UDP-Schnittstelle(User Datagram Protocol) zum Senden der Einstellungen
var settings_port: int = 5001

#Kommunikation mit Python für KI-Nachrichten
var chat_connection: StreamPeerTCP = StreamPeerTCP.new() #StreamPeerTCP = Godot-Klasse zum Senden und Empfangen von TCP-Daten
var chat_port: int = 5002
var reconnect_timer: float = 0.0 #Vergangene Zeit bis zum nächsten Verbindungsversuch
var received_response_bytes: PackedByteArray = PackedByteArray() #Speichert empfangene Bytes bis zur vollständigen Antwort

#Benutzereingaben
var input_count: int = 0 #Tasteneingabe
var required_inputs: int = 100 #nötigte Tastendrücker
var total_activity_count: int = 0 #Gesamtanzahl aller erkannten Benutzeraktivitäten

#Dauer des glücklichen Zustands
var happy_timer: float = 0.0 #vergangene Zeit
var happy_duration: float = 2.0 #dauer in Sekunden
var happy_from_input: bool = false # Glücklicher Zustand durch Tastatureingaben ausgelöst

#Dauer des Aufwachens
var waking_up_timer: float = 0.0 #vergangene Zeit seit Beginn des Aufwachens
var waking_up_duration: float = 5.0 #Dauer des Aufwachens in Sekunden

#Dauerhafte Speicherung der Einstellungen
var settings_file: ConfigFile = ConfigFile.new()
const settings_file_path: String = "user://settings.cfg" #Speicherpfad der Konfigurationsdatei
var is_loading_settings: bool = false	#Speichert ob gerade Einstellungen geladen werden

#speichern ki antwort für thinking
var is_waiting_for_answer: bool = false 

#ändert den aktuellen Zustand von Buddy   zusand ändern = parameter übergeben 
func change_state(new_state: BuddyState) -> void:
	if is_waiting_for_answer and new_state != BuddyState.THINKING:  #Verhindert Zustandsänderungen während Antwortgenerierung
		return

	current_state = new_state

#Charakterauswahl
var selected_character: String = "clippy"
var character_synchronized: bool = false	#Speichert, ob der Charakter bereits an Python gesendet wurde

#Eigene Charaktere
const custom_characters_path: String = "user://CustomCharacters/" #Lokaler Speicherort für eigene Charaktere auf dem Benutzer-PC
var selected_texture_state: String = ""			#Merkt sich, für welchen Zustand ein Bild ausgewählt wird
var selected_texture_paths: Dictionary = {} 	#Speichert Dateipfade der Zustandsbilder
var custom_character_names: Array[String] = []  #Speichert die Namen eigener Charaktere
#Aktivitätszähler bearbeiten (customCharakter)
var activity_counter_edit_mode: bool = false	#Aktivitätszähler bearbeiten (customCharakter)
var activity_counter_dragging: bool = false #Speichert, ob der Aktivitätszähler gerade verschoben wird
var activity_counter_drag_offset: Vector2 = Vector2.ZERO #Speichert den Abstand zwischen Maus und Aktivitätszähler beim Anklicken
var activity_counter_background_color: Color = Color(0, 0, 0, 0)
#Sprechblase bearbeiten (customCharakter)
var chat_window_edit_mode: bool = false
var chat_window_dragging: bool = false
var chat_window_drag_offset: Vector2i = Vector2i.ZERO #Abstand zwischen Maus und Sprechblase beim Anklicken
var chat_window_position_offset: Vector2 = Vector2(100, -200) #Abstand zwischen Buddy und Sprechblase

#Dateinamen der Zustandsbilder festlegen (customCharakter)
const character_texture_names: Dictionary = {
	"idle": "buddy_norm.png",
	"blinking": "buddy_blinzeln.png",
	"happy": "buddy_happy.png",
	"tired": "buddy_tired.png",
	"sleeping": "buddy_slepping.png",
	"waking_up": "buddy_waking_up.png",
	"thinking": "buddy_thinking.png"
}

#Charakter wechseln
func change_character(selected_index: int) -> void:
	match selected_index:
		0:
			selected_character = "clippy"
		1:
			selected_character = "BMW E39"
		2:
			selected_character = "merlin"
		3:
			selected_character = "scrat"
		_:
			#Menüeintrag zum Erstellen eines Charakters erkennen (customCharakter)
			if selected_index == custom_character_names.size() + 4:
				$CustomCharacterWindow.popup_centered()
				return

			selected_character = custom_character_names[selected_index - 4]
	
	#Bearbeitungsmodus beim Charakterwechsel deaktivieren (customCharakter)
	change_activity_counter_edit_mode(false)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CustomizeActivityCounterCheckButton.set_pressed_no_signal(false)
	
	change_chat_window_edit_mode(false)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CustomizeChatWindowContainer/CustomizeChatWindowCheckButton.set_pressed_no_signal(false)
	
	#nur bei custom charakteren erlauben
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CustomizeActivityCounterCheckButton.disabled = not (selected_character in custom_character_names)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CustomizeChatWindowContainer/CustomizeChatWindowCheckButton.disabled = not (selected_character in custom_character_names)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/PersonalityTextEdit.editable = (selected_character in custom_character_names)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/SavePersonalityButton.disabled = not (selected_character in custom_character_names)
	character_synchronized = false	#Charakter nach Wiederherstellung der Verbindung erneut senden
	#Hintergrundfarbauswahl customCharakter
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterBackgroundColorContainer/ActivityCounterBackgroundColorPickerButton.disabled = not (selected_character in custom_character_names)
	
	#Schriftfarbauswahl nur bei eigenen Charakteren erlauben (customCharakter)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterFontColorContainer/ActivityCounterFontColorPickerButton.disabled = not (selected_character in custom_character_names)
	#Bearbeitungseinstellungen optisch anpassen (customCharakter)
	if selected_character in custom_character_names:
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterFontColorContainer.modulate = Color(1, 1, 1, 1)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterBackgroundColorContainer.modulate = Color(1, 1, 1, 1)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CustomizeChatWindowContainer.modulate = Color(1, 1, 1, 1)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer.modulate = Color(1, 1, 1, 1)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer.modulate = Color(1, 1, 1, 1)
	else:
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterFontColorContainer.modulate = Color(1, 1, 1, 0.4)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterBackgroundColorContainer.modulate = Color(1, 1, 1, 0.4)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CustomizeChatWindowContainer.modulate = Color(1, 1, 1, 0.4)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer.modulate = Color(1, 1, 1, 0.4)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer.modulate = Color(1, 1, 1, 0.4)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/PersonalityTextEdit.text = ""		#Persönlichkeitsfeld bei Standardcharakteren leeren
	load_character_textures()
	update_activity_counter_style()
	save_settings()

#Dateiauswahl für ein Zustandsbild öffnen(customCharakter)
func select_character_texture(texture_state: String) -> void:
	selected_texture_state = texture_state												#OS.SYSTEM_DIR_DOWNLOADS= Konstante für den Downloads-Ordner
	$CustomCharacterWindow/CharacterTextureFileDialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)	#current_dir=Aktuelles Verzeichnis des FileDialogs ;OS.get_system_dir()= Ermittelt den Pfad eines Systemordners
	$CustomCharacterWindow/CharacterTextureFileDialog.popup_centered() 		#Öffnet den Dateiauswahldialog mittig

#Ausgewähltes Bild überprüfen und Dateipfad zuordnen (customCharakter)
func save_selected_texture(file_path: String) -> void:
	var selected_image: Image = Image.new() #Erstellt ein leeres Bildobjekt im Arbeitsspeicher, in das die Bilddaten zur Überprüfung geladen werden
	var load_result: Error = selected_image.load(file_path)

	if load_result != OK:
		print("Das Bild konnte nicht geladen werden")
		return
		
	selected_texture_paths[selected_texture_state] = file_path 	#Speichert den Dateipfad im Dictionary
	print("Bild erfolgreich geladen: ", file_path)

	#Dateiname und Statusanzeige aktualisieren (customCharakter)
	match selected_texture_state:
		"idle":
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/IdleTextureContainer/IdleTextureButton.text = file_path.get_file()		#get_file() = Gibt nur den Dateinamen inklusive Dateiendung zurück, ohne den restlichen Dateipfad
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/IdleTextureContainer/IdleTextureStatusLabel.text = "✅"
		"blinking":
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/BlinkingTextureContainer/BlinkingTextureButton.text = file_path.get_file()
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/BlinkingTextureContainer/BlinkingTextureStatusLabel.text = "✅"
		"happy":
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/HappyTextureContainer/HappyTextureButton.text = file_path.get_file()
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/HappyTextureContainer/HappyTextureStatusLabel.text = "✅"
		"tired":
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/TiredTextureContainer/TiredTextureButton.text = file_path.get_file()
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/TiredTextureContainer/TiredTextureStatusLabel.text = "✅"
		"sleeping":
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/SleepingTextureContainer/SleepingTextureButton.text = file_path.get_file()
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/SleepingTextureContainer/SleepingTextureStatusLabel.text = "✅"
		"waking_up":
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/WakingUpTextureContainer/WakingUpTextureButton.text = file_path.get_file()
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/WakingUpTextureContainer/WakingUpTextureStatusLabel.text = "✅"
		"thinking":
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/ThinkingTextureContainer/ThinkingTextureButton.text = file_path.get_file()
			$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/ThinkingTextureContainer/ThinkingTextureStatusLabel.text = "✅"

	update_create_character_button()

#Charakternamen/Statusanzeige (customCharakter)
func check_character_name(character_name: String) -> void:
	character_name = character_name.strip_edges() #Entfernt Leerzeichen am Anfang und Ende

	#Reservierte Windows-Gerätenamen, die nicht als Datei- oder Ordnernamen verwendet werden dürfen (Details im Cheatsheet)
	var reserved_names: Array[String] = [
		"CON", "PRN", "AUX", "NUL",
		"COM1", "COM2", "COM3", "COM4", "COM5", "COM6", "COM7", "COM8", "COM9",
		"LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6", "LPT7", "LPT8", "LPT9",
		"COM¹", "COM²", "COM³", "LPT¹", "LPT²", "LPT³"
	]

	#reservierten Buddy Namen
	var existing_characters: Array[String] = ["clippy", "bmw e39", "merlin", "scrat"]

	if character_name.is_empty() or not character_name.is_valid_filename():
		$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterNameContainer/CharacterNameStatusLabel.text = "❌"
	elif character_name.get_slice(".", 0).strip_edges().to_upper() in reserved_names:	#to_upper() = Wandelt alle Buchstaben einer Zeichenkette in Großbuchstaben um;get_slice() = Teilt eine Zeichenkette anhand eines Trennzeichens auf und gibt den Abschnitt am angegebenen Index zurück
		$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterNameContainer/CharacterNameStatusLabel.text = "❌"
	elif character_name.ends_with("."):
		$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterNameContainer/CharacterNameStatusLabel.text = "❌"
	elif character_name.to_lower() in existing_characters:	#to_lower() = Wandelt alle Buchstaben einer Zeichenkette in Kleinbuchstaben um
		$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterNameContainer/CharacterNameStatusLabel.text = "❌"
	elif DirAccess.dir_exists_absolute(custom_characters_path + character_name):	#dir_exists_absolute() = Überprüft, ob ein Ordner unter dem angegebenen Pfad existiert
		$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterNameContainer/CharacterNameStatusLabel.text = "❌"
	else:
		$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterNameContainer/CharacterNameStatusLabel.text = "✅"

	update_create_character_button()

#Speicherbutton bei vollständigen Eingaben freischalten (customCharakter)
func update_create_character_button() -> void:
	var name_valid: bool = $CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterNameContainer/CharacterNameStatusLabel.text == "✅"
	var all_textures_selected: bool = selected_texture_paths.size() == 7

	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CreateCharacterButton.disabled = not (name_valid and all_textures_selected)

#Eigenen Charakter erstellen und speichern (customCharakter)
func create_custom_character() -> void:
	var character_name: String = $CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterNameContainer/CharacterNameLineEdit.text.strip_edges()
	var character_personality: String = $CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/PersonalityTextEdit.text
	
	#Eingaben erneut überprüfen
	check_character_name(character_name)
	if $CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CreateCharacterButton.disabled:
		return

	var character_folder: String = custom_characters_path + character_name + "/"

	#Charakterordner erstellen
	var folder_result: Error = DirAccess.make_dir_recursive_absolute(character_folder)

	if folder_result != OK:
		print("Charakterordner konnte nicht erstellt werden")
		return
	
	#bilder speichern
	for texture_state in character_texture_names:
		var source_path: String = selected_texture_paths[texture_state] #Ursprünglicher Dateipfad
		var target_path: String = character_folder + character_texture_names[texture_state] #Neuer Dateipfad

		var selected_image: Image = Image.new()
		var load_result: Error = selected_image.load(source_path)

		if load_result != OK:
			print("Bild konnte nicht geladen werden: ", source_path)
			remove_incomplete_character(character_folder)
			return

		var save_result: Error = selected_image.save_png(target_path) #Speichert das Bild als PNG

		if save_result != OK:
			print("Bild konnte nicht gespeichert werden: ", target_path)
			remove_incomplete_character(character_folder)
			return

		print("Bild erfolgreich gespeichert: ", target_path)

	#Konfigurationsdatei für die Charakterpersönlichkeit erstellen
	var character_settings: ConfigFile = ConfigFile.new()
	character_settings.set_value("character", "personality", character_personality)
	character_settings.save(character_folder + "settings.cfg")
	
	print("Charakter erfolgreich erstellt: ", ProjectSettings.globalize_path(character_folder))
	check_character_name(character_name)
	$CustomCharacterWindow.hide()


#Unvollständig gespeicherten Charakter entfernen (customCharakter)
func remove_incomplete_character(character_folder: String) -> void:
	for texture_state in character_texture_names:
		var file_path: String = character_folder + character_texture_names[texture_state]

		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(file_path)

	DirAccess.remove_absolute(character_folder)

#Gespeicherte Charaktere suchen (customCharakter)
func find_custom_characters() -> void:
	custom_character_names.clear() #Leert die Liste vor jeder neuen Suche

	if not DirAccess.dir_exists_absolute(custom_characters_path):
		return

	var character_folders: PackedStringArray = DirAccess.get_directories_at(custom_characters_path) #get_directories_at() = Gibt alle Unterordner eines angegebenen Ordners zurück

	for character_name in character_folders:
		var character_folder: String = custom_characters_path + character_name + "/"
		var all_textures_exist: bool = true

		#Überprüft, ob alle sieben Bilder vorhanden sind
		for texture_state in character_texture_names:
			if not FileAccess.file_exists(character_folder + character_texture_names[texture_state]):
				all_textures_exist = false
				break

		if all_textures_exist:
			custom_character_names.append(character_name) #Fügt den Charakternamen zur Liste hinzu

	#Menüeintrag zum Erstellen eines Charakters entfernen (customCharakter)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.remove_item(4)

	#Eigene Charaktere zum Auswahlmenü hinzufügen (customCharakter)
	for character_name in custom_character_names:
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.add_item(character_name)	#add_item() = Fügt den jeweiligen wert als neuen Eintrag zum Auswahlmenü hinzu

	#Menüeintrag zum Erstellen eines Charakters zuletzt hinzufügen (customCharakter)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.add_item("Eigenen Charakter erstellen")

#Bearbeitungsmodus des Aktivitätszählers ändern (customCharakter)
func change_activity_counter_edit_mode(is_enabled: bool) -> void:
	activity_counter_edit_mode = is_enabled
	
	if not is_enabled:
		activity_counter_dragging = false
	
	update_activity_counter_border()

#Schriftfarbe des Aktivitätszählers ändern (customCharakter)
func change_activity_counter_font_color(selected_color: Color) -> void:
	if selected_character not in custom_character_names:
		return

	$ActivityLabel.add_theme_color_override("font_color", selected_color)
	save_custom_character_settings()

#Hintergrundfarbe des Aktivitätszählers ändern (customCharakter)
func change_activity_counter_background_color(selected_color: Color) -> void:
	
	if selected_character not in custom_character_names:
		return
	
	var background_style: StyleBoxFlat = StyleBoxFlat.new()
		
	background_style.bg_color = selected_color
	background_style.set_corner_radius_all(40)
	$ActivityLabel.add_theme_stylebox_override("normal", background_style)
	
	activity_counter_background_color = selected_color
	save_custom_character_settings()

#Umrandung des Aktivitätszählers im Bearbeitungsmodus (customCharakter)
func update_activity_counter_border() -> void:
	if selected_character not in custom_character_names:
		$ActivityLabel.remove_theme_stylebox_override("normal")
		return

	var background_style: StyleBoxFlat = StyleBoxFlat.new()
	var activity_counter_border_color: Color = Color("#ffffff")
	
	background_style.bg_color = activity_counter_background_color
	background_style.set_corner_radius_all(40)
	background_style.border_color = activity_counter_border_color
	
	if activity_counter_edit_mode:
		background_style.set_border_width_all(5)
	else:
		background_style.set_border_width_all(0)
		
	$ActivityLabel.add_theme_stylebox_override("normal", background_style)


#Bearbeitungsmodus der Sprechblase ändern (customCharakter)
func change_chat_window_edit_mode(is_enabled: bool) -> void:
	chat_window_edit_mode = is_enabled

	if not is_enabled:
		chat_window_dragging = false

	update_chat_window_border()

#Umrandung der Sprechblase im Bearbeitungsmodus aktualisieren
func update_chat_window_border() -> void:
	var border_enabled: bool = false

	if selected_character in custom_character_names:
		border_enabled = chat_window_edit_mode

	$"../ChatWindow/Sprechblase".material.set_shader_parameter("border_enabled", border_enabled)

#Sprechblase verschieben (customCharakter)
func handle_chat_window_input(input_event: InputEvent) -> void:
	if not chat_window_edit_mode:
		return

	if input_event is InputEventMouseButton:
		if input_event.button_index == MOUSE_BUTTON_LEFT:
			if input_event.pressed:
				chat_window_dragging = true
				chat_window_drag_offset = DisplayServer.mouse_get_position() - $"../ChatWindow".position
			else:
				if chat_window_dragging:
					chat_window_dragging = false
					var size_multiplier: float = get_window().size.x / 256.0
					chat_window_position_offset = Vector2($"../ChatWindow".position - get_window().position) / size_multiplier
					save_custom_character_settings()
		
	if input_event is InputEventMouseMotion and chat_window_dragging:
		$"../ChatWindow".position = DisplayServer.mouse_get_position() - chat_window_drag_offset

#Persönlichkeit speichern (customCharakter)
func save_character_personality() -> void:
	if selected_character not in custom_character_names:
		return

	var character_settings_path: String = custom_characters_path + selected_character + "/settings.cfg"
	var character_settings: ConfigFile =  ConfigFile.new()

	#Bestehende Konfigurationsdatei laden
	character_settings.load(character_settings_path)

	#Eingegebene Persönlichkeit auslesen
	var character_personality: String = $SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/PersonalityTextEdit.text

	#Persönlichkeit in der Konfiguration hinterlegen
	character_settings.set_value("character", "personality", character_personality)

	#Konfigurationsdatei speichern
	var save_result: Error = character_settings.save(character_settings_path)
	
	if save_result == OK:		#OK entspricht dem Wert 0 und bedeutet, dass kein Fehler aufgetreten ist
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/PersonalityStatusLabel.text = "Persönlichkeit erfolgreich gespeichert"

#Einstellungen des eigenen Charakters speichern (customCharakter)
func save_custom_character_settings() -> void:
	if selected_character not in custom_character_names:
		return

	var character_settings_path: String = custom_characters_path + selected_character + "/settings.cfg"
	var character_settings: ConfigFile = ConfigFile.new()

	character_settings.load(character_settings_path)

	#Position des Aktivitätszählers speichern
	character_settings.set_value("activity_counter", "position", $ActivityLabel.position)
	#Schriftfarbe des Aktivitätszählers speichern
	character_settings.set_value("activity_counter", "font_color", $ActivityLabel.get_theme_color("font_color"))
	#Hintergrund Aktuvutätszahler
	character_settings.set_value("activity_counter", "background_color", activity_counter_background_color)
	
	#Position der Sprechblase speichern (customCharakter)
	character_settings.set_value("chat_window", "position_offset", chat_window_position_offset)
	character_settings.save(character_settings_path)

#Einstellungen des eigenen Charakters laden (customCharakter)
func load_custom_character_settings() -> void:
	var character_settings_path: String = custom_characters_path + selected_character + "/settings.cfg"
	var character_settings: ConfigFile = ConfigFile.new()

	character_settings.load(character_settings_path) #Konfigurationsdatei laden

	#Position des Aktivitätszählers laden
	$ActivityLabel.position = character_settings.get_value("activity_counter", "position", Vector2(0, 0))
	#Schriftfarbe des Aktivitätszählers laden
	var saved_font_color: Color = character_settings.get_value("activity_counter", "font_color", Color("#000000"))
	$ActivityLabel.add_theme_color_override("font_color", saved_font_color)
	#Hintergrundfarbe Aktivitätszahler laden (customCharakter)
	activity_counter_background_color = character_settings.get_value("activity_counter", "background_color", Color(0, 0, 0, 0))
	var background_style: StyleBoxFlat = StyleBoxFlat.new()
	background_style.bg_color = activity_counter_background_color
	background_style.set_corner_radius_all(40)
	$ActivityLabel.add_theme_stylebox_override("normal", background_style)
	
	#Position der Sprechblase laden (customCharakter)
	chat_window_position_offset = character_settings.get_value("chat_window", "position_offset", Vector2(100, -200))

	#Persönlichkeit laden 
	var character_personality: String = character_settings.get_value("character", "personality", "")
	#Geladene Persönlichkeit im Textfeld anzeigen
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/PersonalityTextEdit.text = character_personality

#Design des Aktivitätszählers anpassen
func update_activity_counter_style() -> void:
	match selected_character:
		"clippy":
			$ActivityLabel.position = Vector2(218.655, -86.091)
			$ActivityLabel.size = Vector2(256.203, 123.214)
			$ActivityLabel.rotation_degrees = 4.9
			$ActivityLabel.add_theme_color_override("font_color", Color("#110000"))
			$ActivityLabel.remove_theme_stylebox_override("normal")
		"BMW E39":
			$ActivityLabel.position = Vector2(-250, 350)
			$ActivityLabel.size = Vector2(500, 60)
			$ActivityLabel.rotation_degrees = 0.0
			$ActivityLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER #Zahl horizontal zentrieren
			$ActivityLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER #Zahl vertikal zentrieren
			$ActivityLabel.add_theme_color_override("font_color", Color("#ffffff"))
		
			#Hintergrund des Aktivitätszählers
			var background_style: StyleBoxFlat = StyleBoxFlat.new()
			background_style.bg_color = Color("#0055cc80")	#50 % Deckkraft
			background_style.set_corner_radius_all(40) 			#abgerundete Eckenken ab
			
			$ActivityLabel.add_theme_stylebox_override("normal", background_style) #Weist dem Aktivitätszähler den neuen Hintergrund zu
		"merlin":
			$ActivityLabel.position = Vector2(135, 450)
			$ActivityLabel.size = Vector2(200, 60)
			$ActivityLabel.rotation_degrees = 0.0
			$ActivityLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			$ActivityLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			$ActivityLabel.add_theme_color_override("font_color", Color("#ffffff"))
			$ActivityLabel.remove_theme_stylebox_override("normal")
		"scrat":
			$ActivityLabel.position = Vector2(-50, 450)
			$ActivityLabel.size = Vector2(250, 60)
			$ActivityLabel.rotation_degrees = 0.0
			$ActivityLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			$ActivityLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			$ActivityLabel.add_theme_color_override("font_color", Color("#fff0d6"))

			var background_style: StyleBoxFlat = StyleBoxFlat.new()
			background_style.bg_color = Color("#65432180")
			background_style.set_corner_radius_all(40)
			$ActivityLabel.add_theme_stylebox_override("normal", background_style)
		#Aktivitätszähler für eigene Charaktere anpassen (customCharakter)
		_:
			if selected_character in custom_character_names:
				$ActivityLabel.rotation_degrees = 0.0
				$ActivityLabel.size = Vector2(250, 60)
				$ActivityLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				$ActivityLabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				$ActivityLabel.add_theme_color_override("font_color", Color("#000000"))
				$ActivityLabel.remove_theme_stylebox_override("normal")
				load_custom_character_settings()

				#Schriftfarbe in die Farbauswahl übernehmen (customCharakter)
				$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterFontColorContainer/ActivityCounterFontColorPickerButton.color = $ActivityLabel.get_theme_color("font_color")

#bilder von Buddy
var idle_texture: Texture2D
var blinking_texture: Texture2D
var happy_texture: Texture2D
var tired_texture: Texture2D
var sleeping_texture: Texture2D
var waking_up_texture: Texture2D
var thinking_texture: Texture2D

#Gespeichertes Bild als Textur laden (customCharakter)
func load_custom_texture(file_path: String) -> Texture2D:
	var selected_image: Image = Image.load_from_file(file_path) #Lädt das gespeicherte Bild

	if selected_image == null or selected_image.is_empty():
		return null	#funktion beenden bei fehler

	return ImageTexture.create_from_image(selected_image) #Erstellt eine verwendbare Textur aus dem Bild

#Texturen des ausgewählten Charakters laden
func load_character_textures() -> void:
	#Eigene Charakterbilder laden (customCharakter)
	if selected_character in custom_character_names:
		var custom_texture_path: String = custom_characters_path + selected_character + "/"

		idle_texture = load_custom_texture(custom_texture_path + "buddy_norm.png")
		blinking_texture = load_custom_texture(custom_texture_path + "buddy_blinzeln.png")
		happy_texture = load_custom_texture(custom_texture_path + "buddy_happy.png")
		tired_texture = load_custom_texture(custom_texture_path + "buddy_tired.png")
		sleeping_texture = load_custom_texture(custom_texture_path + "buddy_slepping.png")
		waking_up_texture = load_custom_texture(custom_texture_path + "buddy_waking_up.png")
		thinking_texture = load_custom_texture(custom_texture_path + "buddy_thinking.png")

		update_buddy()
		return

	var texture_path: String = "res://assets/textures/" + selected_character + "/" #Setzt den Dateipfad aus dem Hauptordner und dem ausgewählten Charakterordner zusammen

	idle_texture = load(texture_path + "buddy_norm.png") 			#load() = Lädt eine Ressource während der Laufzeit
	blinking_texture = load(texture_path + "buddy_blinzeln.png")
	happy_texture = load(texture_path + "buddy_happy.png")
	tired_texture = load(texture_path + "buddy_tired.png")
	sleeping_texture = load(texture_path + "buddy_slepping.png")
	waking_up_texture = load(texture_path + "buddy_waking_up.png")
	thinking_texture = load(texture_path + "buddy_thinking.png")

	update_buddy()

#aktuellen Zustand von Buddy
func update_buddy() -> void:
	match current_state:
		BuddyState.IDLE:
			texture = idle_texture
			print("Buddy ist im Normalzustand")

		BuddyState.BLINKING:
			texture = blinking_texture
			print("Buddy blinzelt")

		BuddyState.HAPPY:
			texture = happy_texture
			print("Buddy ist glücklich")

		BuddyState.THINKING:
			texture = thinking_texture
			print("Buddy denkt nach")

		BuddyState.TIRED:
			texture = tired_texture
			print("Buddy wird müde")

		BuddyState.SLEEPING:
			texture = sleeping_texture
			print("Buddy schläft")

		BuddyState.WAKINGUP:
			texture = waking_up_texture
			print("Buddy wacht auf")

		BuddyState.REACTING:
			print("Buddy reagiert")
			
#zählt Tastendrücke
func count_input() -> void:
	input_count = input_count + 1
	print(input_count)
	total_activity_count = total_activity_count + 1
	$ActivityLabel.text = str(total_activity_count) #str() = Wandelt die Ganzzahl in eine Zeichenkette um

	if input_count >= required_inputs and (current_state == BuddyState.IDLE or current_state == BuddyState.BLINKING):
		input_count = 0
		happy_timer = 0.0
		happy_from_input = true
		change_state(BuddyState.HAPPY)
		update_buddy()	
	
#Fenster Verschieben	
func _input(input_event: InputEvent) -> void:			#-> was die funktion zurück gibt void = keine rückgabe
	#Aktivitätszähler mit der Maus verschieben (customCharakter)
	if activity_counter_edit_mode:
		if input_event is InputEventMouseButton:
			if input_event.button_index == MOUSE_BUTTON_LEFT:
				if input_event.pressed:
					if $ActivityLabel.get_rect().has_point(to_local(input_event.position)):
						activity_counter_dragging = true
						activity_counter_drag_offset = to_local(input_event.position) - $ActivityLabel.position
						return
				else:
					if activity_counter_dragging:
						activity_counter_dragging = false
						save_custom_character_settings()
						return

		if input_event is InputEventMouseMotion and activity_counter_dragging:
			$ActivityLabel.position = to_local(input_event.position) - activity_counter_drag_offset
			return

	#Normale Mausinteraktionen
	if input_event is InputEventMouseButton:
		if input_event.button_index == MOUSE_BUTTON_LEFT and input_event.pressed:
			if get_rect().has_point(to_local(input_event.position)):
				happy_from_input = false    #Mausinteraktion als Auslöser festlegen
				change_state(BuddyState.HAPPY)
				update_buddy()
				DisplayServer.window_start_drag()		#Übergibt das Verschieben des Fensters an Windows
	
		elif input_event.button_index == MOUSE_BUTTON_RIGHT and input_event.pressed:
			if get_rect().has_point(to_local(input_event.position)):		#get_rect()	= Ermittelt den rechteckigen Bereich des Sprite2D in den lokalen Koordinaten ; has_point() = Überprüft, ob sich ein bestimmter Punkt innerhalb dieses Rechtecks befindet
				$PopupMenu.position = DisplayServer.mouse_get_position() #Menü an der aktuellen Mausposition platzieren
				$PopupMenu.popup() #Öffnet das Rechtsklick-Menü

		elif input_event.button_index == MOUSE_BUTTON_MIDDLE and input_event.pressed:
			if get_rect().has_point(to_local(input_event.position)):
				if $"../ChatWindow".visible:		#../=eine Ebene im Szenenbaum nach oben gehen
					$"../ChatWindow".hide()
				else:
					update_chat_position()
					$"../ChatWindow".show()

#Position der Sprechblase aktualisieren
func update_chat_position() -> void:
	#Automatische Positionierung im Bearbeitungsmodus verhindern (customCharakter)
	if chat_window_edit_mode:
		return

	var chat_offset: Vector2i = Vector2i(100, -200) #Standardabstand der Sprechblase zum Buddy-Fenster

	match selected_character:
		"clippy":
			chat_offset = Vector2i(100, -200)
		"BMW E39":
			chat_offset = Vector2i(110, -170)
		"merlin":
			chat_offset = Vector2i(130, -200)
		"scrat":
			chat_offset = Vector2i(140, -190)
		_:
			if selected_character in custom_character_names:
				chat_offset = chat_window_position_offset
			
	var size_multiplier: float = get_window().size.x / 256.0 #Berechnet den aktuellen Größenfaktor von Buddy
	var chat_position: Vector2i = get_window().position + Vector2i(Vector2(chat_offset) * size_multiplier) #Passt den Abstand proportional an die Größe von Buddy an

	if $"../ChatWindow".position != chat_position:
		$"../ChatWindow".position = chat_position

#Chatnachricht an Python senden
func send_chat_message() -> void:
	print("Senden-Button wurde gedrückt")
	var user_message: String = $"../ChatWindow/Sprechblase/MarginContainer/VBoxContainer/HBoxContainer/LineEdit".text #Liest den eingegebenen Text aus
	if user_message.is_empty():     #Überprüft, ob das Eingabefeld leer ist
		return
		
	   #chat_connection.put_data(user_message.to_utf8_buffer()) #to_utf8_buffer() = Wandelt Text in Bytes um; put_data() = Sendet die Bytes über TCP
	if chat_connection.get_status() == StreamPeerTCP.STATUS_CONNECTED:      #Überprüft, ob die TCP-Verbindung hergestellt wurde
		var send_result: Error = chat_connection.put_data((user_message + "\n").to_utf8_buffer()) #Sendet die Nachricht als Bytes über TCP

		if send_result == OK:
			print("Nachricht gesendet:", user_message)
			is_waiting_for_answer = true
			change_state(BuddyState.THINKING)
			update_buddy()
			$"../ChatWindow/Sprechblase/MarginContainer/VBoxContainer/ChatMessages".text += "\n\n[color=#003399]Du: " + user_message + "[/color]"  #eigene Nachricht zum Chatverlauf hinzufügen/eigene farbe 
			$"../ChatWindow/Sprechblase/MarginContainer/VBoxContainer/HBoxContainer/LineEdit".clear()  #Eingabefeld leeren
		else:
			print("Nachricht konnte nicht gesendet werden")
	else:
		print("Keine Verbindung zur KI")

#Chat mit Enter-Taste senden
func send_chat_message_with_enter(submitted_text: String) -> void:
	send_chat_message()

#Antwort von Python empfangen und anzeigen
func receive_chat_message() -> void:
	if chat_connection.get_status() != StreamPeerTCP.STATUS_CONNECTED:		#StreamPeerTCP = eine Godot-Klasse, die eine TCP-Verbindung herstellen und verwalten kann
		return

	var available_bytes: int = chat_connection.get_available_bytes()  #Anzahl der verfügbaren Bytes

	if available_bytes > 0:
		print("Antwort von Python empfangen")
		var received_data: Array = chat_connection.get_data(available_bytes)  #Empfängt die verfügbaren Daten

		if received_data[0] == OK:
			received_response_bytes.append_array(received_data[1])  #Speichert die empfangenen Bytes

			var message_end: int = received_response_bytes.find(10)  #Sucht nach dem abschließenden Zeilenumbruch

			while message_end != -1:
				var received_message: String = received_response_bytes.slice(0, message_end).get_string_from_utf8()  #umwandeln (Bytes in Text)
				var answer = JSON.parse_string(received_message)  #umwandeln (JSON normalen Text)
				print("Empfangene KI-Antwort: ", answer)
				#antwort in sprechblase anzeigen/ersetzen
				var chat_messages: RichTextLabel = $"../ChatWindow/Sprechblase/MarginContainer/VBoxContainer/ChatMessages"  #Zugriff auf den Chatverlauf
				var answer_start: int = chat_messages.get_paragraph_count() + 1  #Berechnet den Anfang der neuen Antwort

				#Bestätigung für gelöschten Gesprächsverlauf
				if answer == "chat_history_cleared":
					chat_messages.text = "Dein bisheriger Gesprächsverlauf wurde gelöscht"	#Ersetzt den bisherigen sichtbaren Gesprächsverlauf
					update_chat_position()	#Aktualisiert Sprechblase
					$"../ChatWindow".show()	#Öffnet die Sprechblase
				else:
					chat_messages.text += "\n\n" + str(answer)
					chat_messages.scroll_to_paragraph(answer_start)

				#Thinking Beenden
				is_waiting_for_answer = false
				change_state(BuddyState.IDLE)
				update_buddy()

				received_response_bytes = received_response_bytes.slice(message_end + 1)   #Löscht die bereits angezeigte Nachricht aus dem Zwischenspeicher, damit sie nicht doppelt angezeigt wird
				message_end = received_response_bytes.find(10)  #Sucht nach weiteren vollständigen Nachrichten

#Auswahl im Rechtsklick-Menü
func handle_menu_selection(menu_item_id: int) -> void:
	match menu_item_id:
		0:
			$SettingsWindow.position = get_window().position + Vector2i(get_window().size.x + 10, 0) #Einstellungsfenster rechts neben Buddy
			$SettingsWindow.show()
		1:
			get_tree().quit() #Beendet die Godot-Anwendung

#Einstellungsfenster schließen
func close_settings_window() -> void:
	$SettingsWindow.hide()

	#Bestätigungsmeldung zurücksetzen
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/PersonalityStatusLabel.text = ""
	#Persönlichkeitsfeld leeren
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/PersonalityTextEdit.text = ""


var original_scale: Vector2 #ursprüngliche Skalierung von Buddy

#Größe von Buddy verändern
func change_buddy_size(selected_size: float) -> void:
	var size_multiplier: float = selected_size / 100.0 #Berechnet den Größenfaktor anhand der eingegebenen Prozentzahl
	var window_size: int = int(256 * size_multiplier) #Berechnet die neue Fenstergröße

	get_window().min_size = Vector2i(window_size, window_size) #Verändert die kleinste erlaubte Fenstergröße
	get_window().size = Vector2i(window_size, window_size) #Verändert die Fenstergröße
	scale = original_scale * size_multiplier #Verändert die Größe von Buddy
	position = Vector2(window_size / 2.0, window_size / 2.0) #position buddy
	
	#Sprechblase an die Größe von Buddy anpassen
	$"../ChatWindow".content_scale_size = Vector2i(400, 400)
	$"../ChatWindow".content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	$"../ChatWindow".size = Vector2i(Vector2(400, 400) * size_multiplier)

	#Mausbereich an die Größe der Sprechblase anpassen
	$"../ChatWindow".mouse_passthrough_polygon = PackedVector2Array([
		Vector2(0, 0),
		Vector2(400, 0) * size_multiplier,
		Vector2(400, 250) * size_multiplier,
		Vector2(0, 250) * size_multiplier
	])

	save_settings()
	
#Vordergrundmodus von Buddy verändern
func change_always_on_top(is_enabled: bool) -> void:
	get_window().always_on_top = is_enabled
	save_settings()

#Aktivitätszählers sichbarkeit verändern
func change_activity_counter_visibility(is_enabled: bool) -> void:
	if is_enabled:
		$ActivityLabel.show()
	else:
		$ActivityLabel.hide()
		
	save_settings()

#Benötigte Eingaben bis zum glücklichen Zustand verändern
func change_required_inputs(selected_inputs: float) -> void:
	required_inputs = int(selected_inputs)
	save_settings()

#Dauer des glücklichen Zustands verändern
func change_happy_duration(selected_duration: float) -> void:
	happy_duration = selected_duration
	save_settings()

#Inaktivitätsdauer bis zum müden Zustand verändern
func change_tired_duration(selected_duration: float) -> void:
	var tired_duration: int = int(selected_duration * 60) #umrechnen Minuten in Sekunden
	settings_sender.put_packet(("tired_duration:" + str(tired_duration)).to_utf8_buffer()) #connect_to_host() = Legt die Zieladresse und den Zielport fest;put_packet()	Sendet ein UDP-Datenpaket
	save_settings()

#Inaktivitätsdauer bis zum Schlafzustand verändern
func change_sleep_duration(selected_duration: float) -> void:
	var sleep_duration: int = int(selected_duration * 60)
	settings_sender.put_packet(("sleep_duration:" + str(sleep_duration)).to_utf8_buffer())
	save_settings()

#Dauer des Aufwachens verändern
func change_waking_up_duration(selected_duration: float) -> void:
	waking_up_duration = selected_duration 
	save_settings()

#Windows-Autostart verändern
func change_autostart(is_enabled: bool) -> void:
	var autostart_folder: String = OS.get_environment("APPDATA") + "/Microsoft/Windows/Start Menu/Programs/Startup"	#APPDATA = Pfad zum benutzerspezifischen Anwendungsdatenordner von Windows
									#OS=Godot-Klasse für den Zugriff auf Betriebssystemfunktionen;get_environment() = Liest den Wert einer Umgebungsvariable des Betriebssystems aus
	var autostart_file: String = autostart_folder + "/DesktopBuddy.lnk" #.lnk ist die Dateiendung für Windows-Verknüpfungen.
	var launcher_path: String = OS.get_executable_path().get_base_dir().get_base_dir() + "/Launcher.exe"
	print(launcher_path)
	print(autostart_file)
	
	if is_enabled:
		if not FileAccess.file_exists(launcher_path):			#FileAccess= Überprüft, ob eine Datei existiert;file_exists() = Überprüft, ob eine Datei unter dem angegebenen Dateipfad existiert(Gibt true oder false zurück)
			print("Launcher.exe wurde nicht gefunden")
			return

		var powershell_command: String = "$shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut('" + autostart_file.replace("'", "''") + "'); "	#New-Object= Erstellt ein neues PowerShell-Objek;WScript.Shell= Ermöglicht den Zugriff auf bestimmte Windows-Funktionen;CreateShortcut()= Erstellt ein Verknüpfungsobjekt
		powershell_command += "$shortcut.TargetPath = '" + launcher_path.replace("'", "''") + "'; "		#replace("'", "''") = Ersetzt einfache Anführungszeichen durch zwei einfache Anführungszeichen, damit PowerShell den Dateipfad korrekt verarbeitet
		powershell_command += "$shortcut.Save()"

		var execution_result: int = OS.execute("powershell.exe", ["-NoProfile", "-Command", powershell_command])	#OS.execute()=Führt ein externes Programm aus und wartet auf dessen Beendigung;-NoProfile= Startet PowerShell ohne persönliche Profileinstellungen

		if execution_result == 0 and FileAccess.file_exists(autostart_file):
			print("Autostart aktiviert")
		else:
			print("Autostart konnte nicht aktiviert werden")
	else:
		if FileAccess.file_exists(autostart_file):
			var remove_result: Error = DirAccess.remove_absolute(autostart_file)	#DirAccess = Godot-Klasse zur Verwaltung von Dateien und Ordnern;remove_absolute() = Löscht eine Datei anhand ihres vollständigen Dateipfads

			if remove_result == OK:
				print("Autostart deaktiviert")
			else:
				print("Autostart konnte nicht deaktiviert werden")
		else:
			print("Autostart ist bereits deaktiviert")

#Windows-Autostartstatus überprüfen
func load_autostart() -> void:
	var autostart_folder: String = OS.get_environment("APPDATA") + "/Microsoft/Windows/Start Menu/Programs/Startup"
	var autostart_file: String = autostart_folder + "/DesktopBuddy.lnk"
	var autostart_enabled: bool = FileAccess.file_exists(autostart_file)

	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/AutostartCheckButton.set_pressed_no_signal(autostart_enabled)

#Gesprächsverlauf löschen
func clear_chat_history(is_enabled: bool) -> void:
	if not is_enabled:
		return

	await get_tree().create_timer(0.3).timeout	#Wartet 0,3 Sekunden, ohne das Programm anzuhalten
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ClearChatHistoryCheckButton.set_pressed_no_signal(false)

	if is_waiting_for_answer:
		print("Buddy wartet noch auf eine KI-Antwort")
		return

	if chat_connection.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		chat_connection.put_data("clear_chat_history\n".to_utf8_buffer()) #Sendet den Löschbefehl an Python;\n = Kennzeichnet das Ende der Nachricht
		print("Löschbefehl wurde an Python gesendet")
	else:
		print("Keine Verbindung zur KI")

#langzeitgedächnis
var long_term_memory_enabled: bool = true
var long_term_memory_synchronized: bool = false #Gedächtniseinstellung erfolgreich an Python gesendet

#aktivieren/deaktivieren
func change_long_term_memory(is_enabled: bool) -> void:
	long_term_memory_enabled = is_enabled
	print("Langzeitgedächtnis aktiviert: ", long_term_memory_enabled)
	long_term_memory_synchronized = false #Gedächtniseinstellung muss erneut an Python gesendet werden
	save_settings()

#Langzeitgedächtnis mit Python synchronisieren
func synchronize_long_term_memory() -> void:
	if chat_connection.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		long_term_memory_synchronized = false	#Gedächtniseinstellung muss bei bestehender Verbindung erneut gesendet werden
		return

	#Überprüft, ob die Gedächtniseinstellung noch gesendet werden muss
	if not long_term_memory_synchronized:
		var send_result: Error = chat_connection.put_data(("long_term_memory:" + str(long_term_memory_enabled) + "\n").to_utf8_buffer())

		if send_result == OK:
			long_term_memory_synchronized = true	#Verhindert das wiederholte Senden der Gedächtniseinstellung
			print("Gedächtniseinstellung an Python gesendet")

#Charakter mit Python synchronisieren
func synchronize_character() -> void:
	if chat_connection.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		character_synchronized = false #Charakter muss bei bestehender Verbindung erneut gesendet werden
		return

	#Überprüft, ob der Charakter noch gesendet werden muss
	if not character_synchronized:
		var send_result: Error = chat_connection.put_data(("character:" + selected_character + "\n").to_utf8_buffer())

		if send_result == OK:
			character_synchronized = true #Verhindert das wiederholte Senden des Charakters
			print("Charakter an Python gesendet: ", selected_character)

#Standardeinstellungen wiederherstellen
func reset_settings(is_enabled: bool) -> void:
	if is_enabled:
		change_autostart(false)
		load_autostart()
		is_loading_settings = true

		#Größe von Buddy
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/HBoxContainer/SizeSpinBox.set_value_no_signal(100.0)
		change_buddy_size(100.0)

		#Eingaben bis zum glücklichen Zustand
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/RequiredInputsContainer/RequiredInputsSpinBox.set_value_no_signal(100)
		change_required_inputs(100)

		#Dauer des glücklichen Zustands
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/HappyDurationContainer/HappyDurationSpinBox.set_value_no_signal(2.0)
		change_happy_duration(2.0)

		#Inaktivitätsdauer bis müden Zustand
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/TiredDurationContainer/TiredDurationSpinBox.set_value_no_signal(15.0)
		change_tired_duration(15.0)

		#Inaktivitätsdauer bis Schlafzustand
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/SleepDurationContainer/SleepDurationSpinBox.set_value_no_signal(30.0)
		change_sleep_duration(30.0)

		#Dauer des Aufwachens
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/WakingUpDurationContainer/WakingUpDurationSpinBox.set_value_no_signal(5.0)
		change_waking_up_duration(5.0)

		#Vordergrund
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/AlwaysOnTopCheckButton.set_pressed_no_signal(true)
		change_always_on_top(true)

		#Sichtbarkeit des Aktivitätszählers
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterCheckButton.set_pressed_no_signal(true)
		change_activity_counter_visibility(true)

		#Langzeitgedächtnis
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/LongTermMemoryCheckButton.set_pressed_no_signal(true)
		change_long_term_memory(true)

		#Charakterauswahl
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.select(0)
		change_character(0)

		is_loading_settings = false
		save_settings()

		await get_tree().create_timer(0.3).timeout	#Wartet 0,3 Sekunden, ohne das Programm anzuhalten
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ResetSettingsCheckButton.set_pressed_no_signal(false)
		print("Standardeinstellungen wiederhergestellt")

#Benutzerdefinierte Einstellungen speichern
func save_settings() -> void:
	if is_loading_settings:
		return

	settings_file.set_value("settings", "required_inputs", required_inputs) #set_value() braucht 3 parameter = "settings"=Abschnitt innerhalb der Konfigurationsdatei;"required_inputs"= Name der zu speichernden Einstellung;required_inputs	Aktueller Wert unserer Variable
	settings_file.set_value("settings", "buddy_size", $SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/HBoxContainer/SizeSpinBox.value)
	settings_file.set_value("settings", "happy_duration", happy_duration)
	settings_file.set_value("settings", "tired_duration", $SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/TiredDurationContainer/TiredDurationSpinBox.value)
	settings_file.set_value("settings", "sleep_duration", $SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/SleepDurationContainer/SleepDurationSpinBox.value)
	settings_file.set_value("settings", "waking_up_duration", waking_up_duration)
	settings_file.set_value("settings", "always_on_top", get_window().always_on_top)
	settings_file.set_value("settings", "activity_counter_visible", $ActivityLabel.visible)
	settings_file.set_value("settings", "long_term_memory_enabled", long_term_memory_enabled)
	settings_file.set_value("settings", "selected_character", selected_character)
	
	var save_result: Error = settings_file.save(settings_file_path)
	if save_result == OK:
		print("Einstellungen erfolgreich gespeichert")
	else:
		print("Einstellungen konnten nicht gespeichert werden")

#Benutzerdefinierte Einstellungen laden
func load_settings() -> void:
	var load_result: Error = settings_file.load(settings_file_path)

	if load_result == OK:
		is_loading_settings = true
		print("Einstellungen erfolgreich geladen")

		#Größe von Buddy
		var saved_buddy_size: float = settings_file.get_value("settings", "buddy_size", 100.0)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/HBoxContainer/SizeSpinBox.set_value_no_signal(saved_buddy_size)		#set_value_no_signal=Verhindert das Auslösen von value_changed und damit den doppelten Aufruf der Änderungsfunktion
		change_buddy_size(saved_buddy_size)

		#Benötigte Eingaben bis zum glücklichen Zustand
		var saved_required_inputs: float = settings_file.get_value("settings", "required_inputs", 100)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/RequiredInputsContainer/RequiredInputsSpinBox.set_value_no_signal(saved_required_inputs)
		change_required_inputs(saved_required_inputs)

		#Dauer des glücklichen Zustands
		var saved_happy_duration: float = settings_file.get_value("settings", "happy_duration", 2.0)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/HappyDurationContainer/HappyDurationSpinBox.set_value_no_signal(saved_happy_duration)
		change_happy_duration(saved_happy_duration)

		#Inaktivitätsdauer bis zum müden Zustand
		var saved_tired_duration: float = settings_file.get_value("settings", "tired_duration", 15.0)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/TiredDurationContainer/TiredDurationSpinBox.set_value_no_signal(saved_tired_duration)
		change_tired_duration(saved_tired_duration)

		#Inaktivitätsdauer bis zum Schlafzustand
		var saved_sleep_duration: float = settings_file.get_value("settings", "sleep_duration", 30.0)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/SleepDurationContainer/SleepDurationSpinBox.set_value_no_signal(saved_sleep_duration)
		change_sleep_duration(saved_sleep_duration)

		#Dauer des Aufwachens
		var saved_waking_up_duration: float = settings_file.get_value("settings", "waking_up_duration", 5.0)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/WakingUpDurationContainer/WakingUpDurationSpinBox.set_value_no_signal(saved_waking_up_duration)
		change_waking_up_duration(saved_waking_up_duration)

		#Vordergrundmodus
		var saved_always_on_top: bool = settings_file.get_value("settings", "always_on_top", true)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/AlwaysOnTopCheckButton.set_pressed_no_signal(saved_always_on_top)
		change_always_on_top(saved_always_on_top)

		#Sichtbarkeit des Aktivitätszählers
		var saved_activity_counter_visible: bool = settings_file.get_value("settings", "activity_counter_visible", true)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterCheckButton.set_pressed_no_signal(saved_activity_counter_visible)
		change_activity_counter_visibility(saved_activity_counter_visible)

		#Langzeitgedächtnis
		var saved_long_term_memory_enabled: bool = settings_file.get_value("settings", "long_term_memory_enabled", true)
		$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/LongTermMemoryCheckButton.set_pressed_no_signal(saved_long_term_memory_enabled)
		change_long_term_memory(saved_long_term_memory_enabled)
		
		#Charakterauswahl
		var saved_character: String = settings_file.get_value("settings", "selected_character", "clippy") #Lädt den gespeicherten Charakter; Standardwert ist Clippy

		match saved_character:
			"clippy":
				$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.select(0)
				change_character(0)
			"BMW E39":
				$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.select(1)
				change_character(1)
			"merlin":
				$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.select(2)
				change_character(2)
			"scrat":
				$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.select(3)
				change_character(3)
			_:		##Standardfall innerhalb von match; wird ausgeführt, wenn kein vorheriger Fall zutrifft(wie else if abfragen)
				#Gespeicherten eigenen Charakter wiederherstellen (customCharakter)
				if saved_character in custom_character_names:
					var character_index: int = custom_character_names.find(saved_character) + 4	#find() = Sucht einen Wert innerhalb einer Liste und gibt dessen Index zurück
					$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.select(character_index)
					change_character(character_index)
				else:
					$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.select(0)
					change_character(0)

		is_loading_settings = false
	else:
		print("Keine Einstellungen geladen")

#start von buddy 
func _ready() -> void:
	load_character_textures()
	original_scale = scale #orginale größe Programmstart
	get_window().mode = Window.MODE_WINDOWED
	get_window().min_size = Vector2i(256, 256)  #Kleinste erlaubte Fenstergröße
	get_window().size = Vector2i(256, 256)      #Fenstergröße auf 20 × 20 Pixel
	position = Vector2(128, 128)
	$"../ChatWindow".hide() #Blendet das Chatfenster beim Programmstart aus
	#Mausbereich der Sprechblase festlegen
	$"../ChatWindow".mouse_passthrough_polygon = PackedVector2Array([		#mouse_passthrough_polygon = Definiert den Bereich eines Fensters, der Mausinteraktionen empfängt
		Vector2(0, 0),       #Eckpunkt oben links
		Vector2(400, 0),     #Eckpunkt oben rechts
		Vector2(400, 250),   #Eckpunkt unten rechts
		Vector2(0, 250)      #Eckpunkt unten links
	])

	#blinzeln
	randomize()
	next_blink_time = randf_range(3.0, 7.0)   #zufällige Zeit zwischen 3 und 7 Sekunden für unregelmäßiges Blinzeln

	#tastatureingabe 
	#UDP-Empfänger starten (UDP = User Datagram Protocol, ermöglicht den schnellen Austausch von Nachrichten zwischen den Programmen)
	activity_receiver.bind(activity_port, "127.0.0.1")
	settings_sender.connect_to_host("127.0.0.1", settings_port) #UDP-Sender für Einstellungen,Legt die Zieladresse und den Zielport für ausgehende Nachrichten fest
	
	#TCP-Verbindung zur KI herstellen
	chat_connection.connect_to_host("127.0.0.1", chat_port) #Stellt eine TCP-Verbindung zum Python-Server her
	#Senden-Button mit Funktion verbinden
	$"../ChatWindow/Sprechblase/MarginContainer/VBoxContainer/HBoxContainer/SendButton".pressed.connect(send_chat_message)
	
	#Enter-Taste mit Funktion verbinden
	$"../ChatWindow/Sprechblase/MarginContainer/VBoxContainer/HBoxContainer/LineEdit".text_submitted.connect(send_chat_message_with_enter)

	#Rechtsklick-Menü
	$PopupMenu.id_pressed.connect(handle_menu_selection) #Verbindet die Auswahl eines Menüeintrags mit Funktion

	#Aktivitätszähler
	$ActivityLabel.text = str(total_activity_count)

	#Einstellungsfenster schlißen 
	$SettingsWindow.close_requested.connect(close_settings_window)
	#CustomCharacterFenster schließen
	$CustomCharacterWindow.close_requested.connect($CustomCharacterWindow.hide)
	
	#Ausgewähltes Bild zur Verarbeitung weitergeben (customCharakter)
	$CustomCharacterWindow/CharacterTextureFileDialog.file_selected.connect(save_selected_texture)

	#Dateiauswahl für den zustand verbinden(customCharakter)
	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/IdleTextureContainer/IdleTextureButton.pressed.connect(select_character_texture.bind("idle"))
	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/BlinkingTextureContainer/BlinkingTextureButton.pressed.connect(select_character_texture.bind("blinking"))
	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/HappyTextureContainer/HappyTextureButton.pressed.connect(select_character_texture.bind("happy"))	
	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/TiredTextureContainer/TiredTextureButton.pressed.connect(select_character_texture.bind("tired"))
	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/SleepingTextureContainer/SleepingTextureButton.pressed.connect(select_character_texture.bind("sleeping"))
	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/WakingUpTextureContainer/WakingUpTextureButton.pressed.connect(select_character_texture.bind("waking_up"))
	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/ThinkingTextureContainer/ThinkingTextureButton.pressed.connect(select_character_texture.bind("thinking"))
	
	#Charaktername (customCharakter)
	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterNameContainer/CharacterNameLineEdit.text_changed.connect(check_character_name)
	#Speicherbutton (customCharakter)
	$CustomCharacterWindow/MarginContainer/ScrollContainer/VBoxContainer/CreateCharacterButton.pressed.connect(create_custom_character)
	#Aktivitätszähler bearbeiten (customCharakter)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CustomizeActivityCounterCheckButton.toggled.connect(change_activity_counter_edit_mode)
	#Schriftfarbe des Aktivitätszählers (customCharakter)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterFontColorContainer/ActivityCounterFontColorPickerButton.color_changed.connect(change_activity_counter_font_color)
	#sprechblase bearbeiten (customCharakter)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CustomizeChatWindowContainer/CustomizeChatWindowCheckButton.toggled.connect(change_chat_window_edit_mode)
	$"../ChatWindow".window_input.connect(handle_chat_window_input)
	#Hintergrundfarbe des Aktivitätszählers (customCharakter)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterBackgroundColorContainer/ActivityCounterBackgroundColorPickerButton.color_changed.connect(change_activity_counter_background_color)
	#Persönlichkeit (customCharakter)
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/PersonalityContainer/SavePersonalityButton.pressed.connect(save_character_personality)
	
	#Größeneinstellung
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/HBoxContainer/SizeSpinBox.value_changed.connect(change_buddy_size)

	#Vordergrundeinstellung
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/AlwaysOnTopCheckButton.toggled.connect(change_always_on_top)

	#Sichtbarkeit des Aktivitätszählers
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ActivityCounterCheckButton.toggled.connect(change_activity_counter_visibility)

	#Benötigte Eingaben
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/RequiredInputsContainer/RequiredInputsSpinBox.value_changed.connect(change_required_inputs)

	#Dauer des glücklichen Zustands
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/HappyDurationContainer/HappyDurationSpinBox.value_changed.connect(change_happy_duration) 

	#Inaktivitätsdauer bis zum müden Zustand
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/TiredDurationContainer/TiredDurationSpinBox.value_changed.connect(change_tired_duration) 

	#Inaktivitätsdauer bis zum Schlafzustand
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/SleepDurationContainer/SleepDurationSpinBox.value_changed.connect(change_sleep_duration)

	#Dauer des Aufwachens
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/WakingUpDurationContainer/WakingUpDurationSpinBox.value_changed.connect(change_waking_up_duration)

	#Windows-Autostart
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/AutostartCheckButton.toggled.connect(change_autostart)

	#Standardeinstellungen wiederherstellen
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ResetSettingsCheckButton.toggled.connect(reset_settings)

	#Gesprächsverlauf löschen
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/ClearChatHistoryCheckButton.toggled.connect(clear_chat_history)
	
	#gedächnis an aus
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/LongTermMemoryCheckButton.toggled.connect(change_long_term_memory)

	#charakterauswahl
	$SettingsWindow/MarginContainer/ScrollContainer/VBoxContainer/CharacterSelectionContainer/CharacterOptionButton.item_selected.connect(change_character)

	find_custom_characters()
	load_settings()
	load_autostart()

func _process(delta: float) -> void:		#delta = Zeit, die seit dem letzten Aufruf vergangen ist
	chat_connection.poll() #TCP-Verbindung aktualisieren;poll()=Fragt den aktuellen Zustand der TCP-Verbindung ab und aktualisiert ihn
	synchronize_long_term_memory()
	synchronize_character()
	receive_chat_message() #überprüft, ob eine Antwort von Python angekommen ist

	#TCP-Verbindung erneut herstellen
	if chat_connection.get_status() == StreamPeerTCP.STATUS_NONE or chat_connection.get_status() == StreamPeerTCP.STATUS_ERROR:

		#Thinking bei Verbindungsabbruch beenden
		if is_waiting_for_answer:
			is_waiting_for_answer = false
			change_state(BuddyState.IDLE)
			update_buddy()
			received_response_bytes.clear()  #Leert den Zwischenspeicher
			$"../ChatWindow/Sprechblase/MarginContainer/VBoxContainer/ChatMessages".text += "\n\nDie Verbindung zur KI wurde unterbrochen"

		reconnect_timer += delta

		if reconnect_timer >= 1.0:
			reconnect_timer = 0.0
			chat_connection.disconnect_from_host()
			chat_connection.connect_to_host("127.0.0.1", chat_port)

	#Sprechblase an Buddy binden
	if $"../ChatWindow".visible:
		update_chat_position()

	#Nachrichten von Python empfangen
	while activity_receiver.get_available_packet_count() > 0:
		var received_message: String = activity_receiver.get_packet().get_string_from_utf8()	#get_string_from_utf8()= Wandelt die empfangenen Bytes in Text um
		
		if received_message == "activity":
			if current_state == BuddyState.TIRED:
				change_state(BuddyState.IDLE)
				blink_timer = 0.0
				update_buddy()

		elif received_message == "keyboard_press":
			count_input()

		elif received_message == "mouse_click":
			count_input()

		elif received_message == "sleep":
			change_state(BuddyState.SLEEPING)
			update_buddy()

		elif received_message == "tired":
			change_state(BuddyState.TIRED)
			update_buddy()

		elif received_message == "wake_up":
			waking_up_timer = 0.0
			change_state(BuddyState.WAKINGUP)
			update_buddy()

	#wenn Buddy gerade blinzelt
	if current_state == BuddyState.BLINKING:
		blink_timer = blink_timer + delta

		#prüfen ob das Blinzeln beendet werden soll
		if blink_timer >= blink_duration:
			change_state(BuddyState.IDLE)
			blink_timer = 0.0

			#neuen Zeitpunkt festlegen
			next_blink_time = randf_range(3.0, 7.0)

			update_buddy()

	#wenn Buddy im Normalzustand ist
	elif current_state == BuddyState.IDLE:
		blink_timer = blink_timer + delta

		# Prüfen, ob Buddy blinzeln soll
		if blink_timer >= next_blink_time:
			change_state(BuddyState.BLINKING)
			blink_timer = 0.0
			update_buddy()
			
	#wenn Buddy glücklich ist
	elif current_state == BuddyState.HAPPY:

		#glücklich durch Tastatureingaben
		if happy_from_input:
			happy_timer = happy_timer + delta

			#prüfen ob der glückliche Zustand beendet werden soll
			if happy_timer >= happy_duration:
				happy_timer = 0.0
				happy_from_input = false
				change_state(BuddyState.IDLE)
				blink_timer = 0.0
				update_buddy()

	#glücklich durch Mausinteraktion
		else:
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				change_state(BuddyState.IDLE)
				blink_timer = 0.0
				update_buddy()

	#wenn Buddy gerade aufwacht
	elif current_state == BuddyState.WAKINGUP:
		waking_up_timer = waking_up_timer + delta

		#prüfen ob das Aufwachen beendet werden soll
		if waking_up_timer >= waking_up_duration:
			waking_up_timer = 0.0
			change_state(BuddyState.IDLE)
			blink_timer = 0.0
			update_buddy()
