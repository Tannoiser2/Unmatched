extends Node
## Nodo globale: catalogo, motore, IA, impostazioni, salvataggi, tema e suoni.

const ORO := Color("#d9b35c")
const ORO_SCURO := Color("#8a6a2a")
const INCHIOSTRO := Color("#141018")
const NOTTE := Color("#1d1722")
const VELLUTO := Color("#2a2030")
const PERGAMENA := Color("#efe2c4")
const PERGAMENA_SCURA := Color("#cdbb93")
const SANGUE := Color("#b3372f")
const ACQUA := Color("#3f78a8")
const VIOLA := Color("#7a4f9a")
const VERDE := Color("#4f8f5a")
const COLORI_SQUADRA := [Color("#d9a23a"), Color("#4f8fc8"), Color("#c85a4f"), Color("#5aa86a")]
const COLORI_TIPO := {"attacco": Color("#a8322c"), "difesa": Color("#2f6396"), "versatile": Color("#6d4592"), "stratagemma": Color("#b08a2e")}
const NOMI_TIPO := {"attacco": "Attacco", "difesa": "Difesa", "versatile": "Versatile", "stratagemma": "Stratagemma"}

var cat: Dictionary
var motore: Motore
var ia: IA
var imp := {"volume": 0.7, "velocita": 1.0, "nome": "Giocatore", "consigli": true, "schermo_intero": false}
var font_titoli: Font
var font_testo: Font
var font_grassetto: Font
var font_corsivo: Font
var tema: Theme
var _suoni := {}
var _voci: Array = []
var immagini := {}


func _ready() -> void:
	font_titoli = load("res://font/titoli.woff2")
	font_testo = load("res://font/testo.woff2")
	font_grassetto = load("res://font/testo_grassetto.woff2")
	font_corsivo = load("res://font/testo_corsivo.woff2")
	ricarica()
	var v = Contenuti.leggi_json("user://impostazioni.json")
	for k in v:
		imp[k] = v[k]
	tema = _crea_tema()
	_crea_suoni()
	for i in 6:
		var a = AudioStreamPlayer.new()
		add_child(a)
		_voci.append(a)


func ricarica() -> void:
	cat = Contenuti.carica()
	motore = Motore.new(cat)
	ia = IA.new(motore)
	immagini.clear()


func salva_impostazioni() -> void:
	Contenuti.scrivi_json("user://impostazioni.json", imp)


## Immagine di un contenuto importato o dell'editor (null se non c'è).
func immagine(def: Dictionary, chiave: String) -> Texture2D:
	var nome = str(def.get(chiave, ""))
	if nome == "":
		return null
	var percorso = nome if nome.contains("://") else "%s/%s" % [def.get("_cartella", ""), nome]
	if immagini.has(percorso):
		return immagini[percorso]
	var tx: Texture2D = null
	if percorso.begins_with("res://") and ResourceLoader.exists(percorso):
		tx = load(percorso)
	elif percorso.ends_with(".dat") and FileAccess.file_exists(percorso):
		# immagini WebP distribuite come dati grezzi (non passano dall'importazione di Godot)
		var img2 = Image.new()
		if img2.load_webp_from_buffer(FileAccess.get_file_as_bytes(percorso)) == OK:
			tx = ImageTexture.create_from_image(img2)
	elif FileAccess.file_exists(percorso):
		var img = Image.load_from_file(percorso)
		if img != null:
			tx = ImageTexture.create_from_image(img)
	immagini[percorso] = tx
	return tx


# ───────────────────────── salvataggi ─────────────────────────

func salva_partita(nome: String, dati: Dictionary) -> void:
	dati["quando"] = Time.get_datetime_string_from_system(false, true)
	Contenuti.scrivi_json("user://salvataggi/%s.json" % nome, dati)


func elenco_salvataggi() -> Array:
	var out = []
	var d = DirAccess.open("user://salvataggi")
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json"):
			var v = Contenuti.leggi_json("user://salvataggi/" + f)
			if v.has("stato"):
				v["file"] = f.trim_suffix(".json")
				out.append(v)
	out.sort_custom(func(a, b): return str(a.get("quando", "")) > str(b.get("quando", "")))
	return out


func cancella_salvataggio(nome: String) -> void:
	DirAccess.remove_absolute("user://salvataggi/%s.json" % nome)


# ───────────────────────── tema ─────────────────────────

func riquadro(sfondo: Color, bordo: Color, spessore: int = 2, raggio: int = 10, margine: int = 14) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = sfondo
	sb.border_color = bordo
	sb.set_border_width_all(spessore)
	sb.set_corner_radius_all(raggio)
	sb.set_content_margin_all(margine)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


func _crea_tema() -> Theme:
	var t = Theme.new()
	t.default_font = font_testo
	t.default_font_size = 22
	t.set_stylebox("panel", "PanelContainer", riquadro(Color(NOTTE, 0.94), ORO_SCURO))
	t.set_stylebox("panel", "Panel", riquadro(Color(NOTTE, 0.94), ORO_SCURO))
	var n = riquadro(VELLUTO, ORO_SCURO, 2, 8, 12)
	var h = riquadro(VELLUTO.lightened(0.12), ORO, 2, 8, 12)
	var p = riquadro(ORO_SCURO, ORO, 2, 8, 12)
	var dis = riquadro(Color(VELLUTO, 0.5), Color(ORO_SCURO, 0.4), 2, 8, 12)
	for cls in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", cls, n)
		t.set_stylebox("hover", cls, h)
		t.set_stylebox("pressed", cls, p)
		t.set_stylebox("focus", cls, StyleBoxEmpty.new())
		t.set_stylebox("disabled", cls, dis)
		t.set_font("font", cls, font_titoli)
		t.set_font_size("font_size", cls, 20)
		t.set_color("font_color", cls, PERGAMENA)
		t.set_color("font_hover_color", cls, Color.WHITE)
		t.set_color("font_pressed_color", cls, INCHIOSTRO)
		t.set_color("font_disabled_color", cls, Color(PERGAMENA, 0.35))
	t.set_color("font_color", "Label", PERGAMENA)
	t.set_color("default_color", "RichTextLabel", PERGAMENA)
	t.set_font("normal_font", "RichTextLabel", font_testo)
	t.set_font("bold_font", "RichTextLabel", font_grassetto)
	t.set_font("italics_font", "RichTextLabel", font_corsivo)
	t.set_font_size("normal_font_size", "RichTextLabel", 22)
	t.set_font_size("bold_font_size", "RichTextLabel", 22)
	t.set_font_size("italics_font_size", "RichTextLabel", 22)
	var campo = riquadro(INCHIOSTRO, ORO_SCURO, 1, 6, 8)
	for cls in ["LineEdit", "TextEdit", "SpinBox"]:
		t.set_stylebox("normal", cls, campo)
		t.set_stylebox("focus", cls, riquadro(INCHIOSTRO, ORO, 1, 6, 8))
		t.set_color("font_color", cls, PERGAMENA)
	t.set_stylebox("panel", "PopupMenu", riquadro(NOTTE, ORO_SCURO, 2, 6, 8))
	t.set_stylebox("hover", "PopupMenu", riquadro(ORO_SCURO, ORO, 0, 4, 4))
	t.set_color("font_color", "PopupMenu", PERGAMENA)
	t.set_font_size("font_size", "PopupMenu", 20)
	t.set_stylebox("panel", "TooltipPanel", riquadro(INCHIOSTRO, ORO_SCURO, 1, 6, 8))
	return t


## Combattenti pronti (tutte le abilità automatiche); gli altri restano in grigio e non si scelgono.
func pronti() -> Array:
	var out = []
	for id in cat["combattenti"].keys():
		if not bool(cat["combattenti"][id].get("incompleto", false)):
			out.append(id)
	return out


func titolo(testo: String, misura: int = 34, colore: Color = ORO) -> Label:
	var l = Label.new()
	l.text = testo
	l.add_theme_font_override("font", font_titoli)
	l.add_theme_font_size_override("font_size", misura)
	l.add_theme_color_override("font_color", colore)
	l.custom_minimum_size.x = 60
	return l


func etichetta(testo: String, misura: int = 22, colore: Color = PERGAMENA, larghezza_min: float = 120.0) -> Label:
	var l = Label.new()
	l.text = testo
	l.add_theme_font_size_override("font_size", misura)
	l.add_theme_color_override("font_color", colore)
	l.custom_minimum_size.x = larghezza_min
	return l


func a_capo(l: Label, larghezza_min: float = 260.0) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = larghezza_min
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func pulsante(testo: String, azione: Callable, misura: int = 20) -> Button:
	var b = Button.new()
	b.text = testo
	b.add_theme_font_size_override("font_size", misura)
	b.custom_minimum_size = Vector2(120, 46)
	b.pressed.connect(func():
		suona("tocco")
		azione.call())
	return b


# ───────────────────────── suoni originali, generati qui ─────────────────────────

func _onda(durata: float, f0: float, f1: float, rumore: float, attacco: float = 0.005, armoniche: float = 0.3) -> AudioStreamWAV:
	var freq = 22050
	var n = int(durata * freq)
	var dati = PackedByteArray()
	dati.resize(n * 2)
	var fase = 0.0
	var seme = 12345
	for i in n:
		var t = float(i) / n
		var f = lerp(f0, f1, t)
		fase += TAU * f / freq
		seme = (seme * 1103515245 + 12345) & 0x7fffffff
		var r = float(seme % 2000) / 1000.0 - 1.0
		var env = min(1.0, float(i) / (attacco * freq)) * pow(1.0 - t, 2.2)
		var v = (sin(fase) + armoniche * sin(fase * 2.0) + armoniche * 0.5 * sin(fase * 3.0)) * (1.0 - rumore) + r * rumore
		dati.encode_s16(i * 2, int(clamp(v * env * 0.6, -1.0, 1.0) * 32000))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = freq
	w.data = dati
	return w


func _crea_suoni() -> void:
	_suoni["tocco"] = _onda(0.07, 660, 520, 0.15)
	_suoni["carta"] = _onda(0.16, 900, 300, 0.85, 0.002)
	_suoni["passo"] = _onda(0.12, 180, 120, 0.5)
	_suoni["colpo"] = _onda(0.32, 170, 55, 0.55, 0.001)
	_suoni["parata"] = _onda(0.4, 1250, 1180, 0.1, 0.001, 0.7)
	_suoni["cura"] = _onda(0.5, 520, 880, 0.02, 0.05)
	_suoni["turno"] = _onda(0.45, 392, 523, 0.02, 0.02, 0.5)
	_suoni["vittoria"] = _onda(1.2, 523, 784, 0.02, 0.05, 0.6)
	_suoni["ko"] = _onda(0.8, 220, 60, 0.35, 0.002)
	_suoni["errore"] = _onda(0.18, 160, 140, 0.3)


func suona(nome: String) -> void:
	if float(imp["volume"]) <= 0.01 or not _suoni.has(nome) or _voci.is_empty():
		return
	var a: AudioStreamPlayer = _voci.pop_front()
	_voci.append(a)
	a.stream = _suoni[nome]
	a.volume_db = linear_to_db(float(imp["volume"]))
	a.play()
