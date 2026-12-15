extends Control
## Menu inicial: nome do herói e modo de jogo (solo, criar servidor, entrar em servidor).
## Servidor dedicado sem tela: godot --headless --path <pasta> -- --servidor

var nome: LineEdit
var ip: LineEdit
var _cam: Camera3D
var _centro := Vector3.ZERO
var _giro := 0.0

func _ready() -> void:
	if "--servidor" in OS.get_cmdline_user_args():
		Rede.modo = "servidor"
		get_tree().change_scene_to_file.call_deferred("res://scenes/mundo.tscn")
		return
	theme = UI.tema()
	_fundo_3d()
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.03, 0.08, 0.35)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var p := UI.painel(Color(0.04, 0.05, 0.13, 0.88))
	p.custom_minimum_size = Vector2(520, 0)
	centro.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(vb)
	var titulo := UI.rotulo("VOXEL ONLINE", 46, UI.DOURADO, 10)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(titulo)
	var sub := UI.rotulo("base de MMORPG em Godot", 18, UI.ROXO)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	vb.add_child(UI.rotulo("Nome do herói", 18, Color(0.85, 0.88, 1)))
	nome = LineEdit.new()
	nome.text = Rede.nome
	nome.max_length = 16
	nome.custom_minimum_size.y = 46
	vb.add_child(nome)
	var b1 := UI.botao("Jogar sozinho")
	b1.custom_minimum_size.y = 56
	b1.pressed.connect(_ir.bind("solo"))
	vb.add_child(b1)
	var b2 := UI.botao("Criar servidor e jogar", Color("#3a6ad8"), Color.WHITE)
	b2.custom_minimum_size.y = 56
	b2.pressed.connect(_ir.bind("host"))
	vb.add_child(b2)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	ip = LineEdit.new()
	ip.text = Rede.ip
	ip.placeholder_text = "IP ou endereço (ex.: meujogo.onrender.com)"
	ip.custom_minimum_size = Vector2(0, 52)
	ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ip)
	var b3 := UI.botao("Entrar", Color("#3aa86a"), Color.WHITE)
	b3.custom_minimum_size = Vector2(140, 52)
	b3.pressed.connect(_ir.bind("cliente"))
	hb.add_child(b3)
	var dica := UI.rotulo("Para jogar junto: digite o endereço do seu servidor no Render (ex.: meujogo.onrender.com) ou o IP de quem criou o servidor no mesmo Wi-Fi.", 14, Color(0.7, 0.75, 0.9), 4)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(dica)
	# Gráficos: "Leve" já vem ligado no celular. Se a tela do jogo ficar preta, use Leve.
	var bg := UI.botao("", Color(0.16, 0.18, 0.32), Color.WHITE, 16)
	bg.custom_minimum_size = Vector2(0, 40)
	var rotular := func(): bg.text = "Gráficos: %s (toque para trocar)" % ("Leve" if Dados.leve else "Bonito")
	rotular.call()
	bg.pressed.connect(func():
		Dados.definir_leve(not Dados.leve)
		Dados.trocar_cena("res://scenes/menu.tscn"))
	vb.add_child(bg)

## A vila de noite, com a câmera girando devagar em volta da fonte.
func _fundo_3d() -> void:
	var mapa: Dictionary = Dados.mapas.get("vila", {})
	if mapa.is_empty():
		return
	var mundo3d := Node3D.new()
	add_child(mundo3d)
	MontadorMapa.ambiente(mundo3d, str(mapa.get("ambiente", "noite")))
	var mm := MontadorMapa.new()
	mm.montar(mundo3d, mapa)
	for p in mm.feixes:
		MontadorMapa.feixe(mundo3d, p)
		_centro = p
	_cam = Camera3D.new()
	_cam.fov = 45
	mundo3d.add_child(_cam)
	_cam.current = true
	_process(0.0)

func _process(delta: float) -> void:
	if _cam == null:
		return
	_giro += delta * 0.08
	_cam.global_position = _centro + Vector3(sin(_giro) * 15.0, 9.0, cos(_giro) * 15.0)
	_cam.look_at(_centro + Vector3(0, 1.5, 0))

func _ir(modo: String) -> void:
	Rede.nome = nome.text.strip_edges() if nome.text.strip_edges() != "" else "Herói"
	Rede.ip = ip.text.strip_edges() if ip.text.strip_edges() != "" else "127.0.0.1"
	Rede.modo = modo
	Dados.trocar_cena("res://scenes/selecao.tscn")
