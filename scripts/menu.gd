extends Control
## Menu inicial: nome do herói e modo de jogo (solo, criar servidor, entrar em servidor).
## Servidor dedicado sem tela: godot --headless --path <pasta> -- --servidor

var nome: LineEdit
var ip: LineEdit

func _ready() -> void:
	if "--servidor" in OS.get_cmdline_user_args():
		Rede.modo = "servidor"
		get_tree().change_scene_to_file.call_deferred("res://scenes/mundo.tscn")
		return
	theme = UI.tema()
	var fundo := ColorRect.new()
	fundo.color = Color("#0c1026")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var p := UI.painel()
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

func _ir(modo: String) -> void:
	Rede.nome = nome.text.strip_edges() if nome.text.strip_edges() != "" else "Herói"
	Rede.ip = ip.text.strip_edges() if ip.text.strip_edges() != "" else "127.0.0.1"
	Rede.modo = modo
	get_tree().change_scene_to_file("res://scenes/selecao.tscn")
