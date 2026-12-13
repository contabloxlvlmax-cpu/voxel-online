extends Node
## Carrega tudo da pasta data/ (classes, skins, monstros, mapas).
## Para criar conteúdo novo você só adiciona arquivos .json nessas pastas.
## Também lê user://mods/<pasta>/ — assim dá para adicionar skins sem reexportar o jogo.

var classes := {}
var ordem_classes: Array = []
var skins := {}
var monstros := {}
var mapas := {}

var _mats := {}
var _captura := ""
var _frames := 0
var demo := false
var _quadros_captura := 150

func _ready() -> void:
	_registrar_controles()
	classes = _carregar("classes")
	skins = _carregar("skins")
	monstros = _carregar("monstros")
	mapas = _carregar("mapas")
	ordem_classes = classes.keys()
	ordem_classes.sort_custom(func(a, b): return int(classes[a].get("ordem", 99)) < int(classes[b].get("ordem", 99)))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--captura="):
			_captura = arg.substr(10)
		if arg.begins_with("--quadros="):
			_quadros_captura = int(arg.substr(10))
		if arg == "--demo":
			demo = true

func _process(_d: float) -> void:
	if _captura == "":
		return
	_frames += 1
	if _frames == _quadros_captura:
		var img := get_viewport().get_texture().get_image()
		img.save_png(_captura)
		print("Captura salva em ", _captura)
		get_tree().quit()

func _carregar(pasta: String) -> Dictionary:
	var res := {}
	for base in ["res://data/" + pasta, "user://mods/" + pasta]:
		var dir := DirAccess.open(base)
		if dir == null:
			continue
		for arq in dir.get_files():
			if not arq.ends_with(".json"):
				continue
			var txt := FileAccess.get_file_as_string(base + "/" + arq)
			var d = JSON.parse_string(txt)
			if typeof(d) != TYPE_DICTIONARY:
				push_error("JSON inválido: %s/%s" % [base, arq])
				continue
			d["id"] = arq.get_basename()
			res[d["id"]] = d
	return res

func classe(id: String) -> Dictionary:
	if classes.has(id):
		return classes[id]
	return classes[ordem_classes[0]]

## Material de cor sólida (com cache, para o celular desenhar mais rápido).
func mat(cor: Color, brilho := false) -> StandardMaterial3D:
	var chave := cor.to_html() + ("b" if brilho else "")
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 1.0
	if brilho:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[chave] = m
	return m

func cor(texto, padrao := Color.WHITE) -> Color:
	return Color.from_string(str(texto), padrao)

func _registrar_controles() -> void:
	var mapa := {
		"mover_cima": [KEY_W, KEY_UP], "mover_baixo": [KEY_S, KEY_DOWN],
		"mover_esq": [KEY_A, KEY_LEFT], "mover_dir": [KEY_D, KEY_RIGHT],
		"atacar": [KEY_SPACE, KEY_J], "hab1": [KEY_1, KEY_K], "hab2": [KEY_2, KEY_L],
		"hab3": [KEY_3, KEY_U], "suprema": [KEY_R, KEY_I], "esquiva": [KEY_SHIFT], "pocao": [KEY_Q],
	}
	for acao in mapa:
		if InputMap.has_action(acao):
			continue
		InputMap.add_action(acao)
		for k in mapa[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(acao, ev)
