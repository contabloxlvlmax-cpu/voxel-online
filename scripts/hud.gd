class_name Hud
extends CanvasLayer
## Interface durante o jogo: vida/mana, XP, missão, avisos, chat e controles de toque.

var mundo: Node = null
var jogador: Jogador = null
var raiz: Control
var controles: ControlesToque
var retrato: Retrato
var lb_nome: Label
var barra_hp: ProgressBar
var barra_mp: ProgressBar
var barra_xp: ProgressBar
var lb_zona: Label
var lb_coord: Label
var lb_missao: Label
var lb_online: Label
var lb_aviso: Label
var lb_combo: Label
var lb_buffs: Label
var painel_dialogo: PanelContainer
var lb_dialogo_nome: Label
var lb_dialogo: Label
var lb_chat: Label
var entrada_chat: LineEdit
var _aviso_t := 0.0
var _chat: Array = []

class Retrato extends Control:
	var cor := Color.GRAY
	var letra := "?"
	func _draw() -> void:
		var c := size * 0.5
		var r: float = min(size.x, size.y) * 0.5
		draw_circle(c, r, UI.DOURADO)
		draw_circle(c, r - 4, cor.darkened(0.3))
		draw_circle(c, r - 10, cor)
		var f := ThemeDB.fallback_font
		draw_string_outline(f, Vector2(0, c.y + 13), letra, HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, 6, Color.BLACK)
		draw_string(f, Vector2(0, c.y + 13), letra, HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, Color.WHITE)

func _ready() -> void:
	layer = 10
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = UI.tema()
	add_child(raiz)
	controles = ControlesToque.new()
	raiz.add_child(controles)

	# --- status (canto superior esquerdo)
	var p := UI.painel()
	p.position = Vector2(12, 10)
	p.custom_minimum_size = Vector2(380, 0)
	raiz.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	p.add_child(hb)
	retrato = Retrato.new()
	retrato.custom_minimum_size = Vector2(74, 74)
	hb.add_child(retrato)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	hb.add_child(vb)
	lb_nome = UI.rotulo("Nv. 1 Herói", 20, UI.DOURADO.lightened(0.3))
	vb.add_child(lb_nome)
	barra_hp = UI.barra(Color("#d83a3a"))
	vb.add_child(barra_hp)
	barra_mp = UI.barra(Color("#3a7ad8"), 18)
	vb.add_child(barra_mp)
	lb_buffs = UI.rotulo("", 14, Color(1, 0.9, 0.6))
	vb.add_child(lb_buffs)

	# --- zona, missão e botões (canto superior direito)
	var dir := VBoxContainer.new()
	dir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dir.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dir.offset_right = -12
	dir.offset_top = 10
	dir.add_theme_constant_override("separation", 6)
	dir.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(dir)
	var pz := UI.painel()
	pz.custom_minimum_size = Vector2(260, 0)
	dir.add_child(pz)
	var vz := VBoxContainer.new()
	pz.add_child(vz)
	lb_zona = UI.rotulo("", 20, Color.WHITE)
	lb_zona.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vz.add_child(lb_zona)
	lb_coord = UI.rotulo("", 14, Color(0.8, 0.85, 1.0))
	lb_coord.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vz.add_child(lb_coord)
	var pm := UI.painel()
	dir.add_child(pm)
	lb_missao = UI.rotulo("", 16, Color(1, 0.9, 0.55))
	pm.add_child(lb_missao)
	lb_online = UI.rotulo("", 14, Color(0.7, 1, 0.7))
	lb_online.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dir.add_child(lb_online)
	var hbb := HBoxContainer.new()
	hbb.alignment = BoxContainer.ALIGNMENT_END
	dir.add_child(hbb)
	var bchat := UI.botao("Chat", Color("#2a3a6a"), Color.WHITE, 18)
	bchat.pressed.connect(_abrir_chat)
	hbb.add_child(bchat)
	var bsair := UI.botao("Sair", Color("#5a2a2a"), Color.WHITE, 18)
	bsair.pressed.connect(func():
		Rede.encerrar()
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	hbb.add_child(bsair)

	# --- XP (embaixo, centro)
	barra_xp = UI.barra(Color("#8a4ad8"), 20)
	barra_xp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	barra_xp.offset_left = -270
	barra_xp.offset_right = 270
	barra_xp.offset_top = -34
	barra_xp.offset_bottom = -12
	raiz.add_child(barra_xp)

	# --- avisos e combo
	lb_aviso = UI.rotulo("", 30, UI.DOURADO.lightened(0.25), 10)
	lb_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	lb_aviso.offset_left = -400
	lb_aviso.offset_right = 400
	lb_aviso.offset_top = 130
	lb_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(lb_aviso)
	lb_combo = UI.rotulo("", 38, Color(1, 1, 1), 10)
	lb_combo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	lb_combo.offset_left = -470
	lb_combo.offset_right = -300
	lb_combo.offset_top = 40
	lb_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(lb_combo)

	# --- diálogo de NPC
	painel_dialogo = UI.painel()
	painel_dialogo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	painel_dialogo.offset_left = -300
	painel_dialogo.offset_right = 300
	painel_dialogo.offset_top = -220
	painel_dialogo.offset_bottom = -50
	painel_dialogo.visible = false
	raiz.add_child(painel_dialogo)
	var vd := VBoxContainer.new()
	painel_dialogo.add_child(vd)
	lb_dialogo_nome = UI.rotulo("", 22, UI.DOURADO)
	vd.add_child(lb_dialogo_nome)
	lb_dialogo = UI.rotulo("", 18)
	lb_dialogo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vd.add_child(lb_dialogo)

	# --- chat
	lb_chat = UI.rotulo("", 15, Color(0.9, 0.95, 1.0))
	lb_chat.position = Vector2(14, 150)
	lb_chat.size = Vector2(420, 160)
	raiz.add_child(lb_chat)
	entrada_chat = LineEdit.new()
	entrada_chat.placeholder_text = "Digite e aperte Enter"
	entrada_chat.position = Vector2(14, 120)
	entrada_chat.size = Vector2(380, 36)
	entrada_chat.visible = false
	entrada_chat.text_submitted.connect(func(t):
		Rede.chat(t)
		entrada_chat.text = ""
		entrada_chat.visible = false)
	raiz.add_child(entrada_chat)

	if mundo:
		lb_zona.text = str(mundo.mapa.get("nome", ""))

func ligar(j: Jogador) -> void:
	jogador = j
	controles.jogador = j
	controles.acao.connect(func(n): j.usar(n))
	for k in ["hab1", "hab2", "hab3", "suprema"]:
		var h = j.habilidade(k)
		if h:
			controles.rotulos[k] = _quebrar(str(h.get("nome", k)))
	retrato.cor = Dados.cor(j.classe.get("cor", "#888888"))
	retrato.letra = str(j.classe.get("nome", "?")).substr(0, 1)
	retrato.queue_redraw()

func _quebrar(nome: String) -> String:
	var partes := nome.split(" ")
	if partes.size() == 1:
		return nome.substr(0, 9)
	var a: String = partes[0]
	var b: String = partes[partes.size() - 1]
	return a.substr(0, 9) + "\n" + b.substr(0, 9)

func aviso(texto: String, dur := 2.5) -> void:
	lb_aviso.text = texto
	_aviso_t = dur

func mostrar_dialogo(nome: String, texto: String) -> void:
	lb_dialogo_nome.text = nome
	lb_dialogo.text = texto
	painel_dialogo.visible = true

func esconder_dialogo() -> void:
	painel_dialogo.visible = false

func adicionar_chat(quem: String, texto: String) -> void:
	_chat.append("%s: %s" % [quem, texto])
	while _chat.size() > 6:
		_chat.pop_front()
	lb_chat.text = "\n".join(_chat)

func _abrir_chat() -> void:
	entrada_chat.visible = not entrada_chat.visible
	if entrada_chat.visible:
		entrada_chat.grab_focus()

func _process(delta: float) -> void:
	_aviso_t -= delta
	lb_aviso.modulate.a = clampf(_aviso_t, 0.0, 1.0)
	if Rede.online():
		lb_online.text = "Online · %d jogador(es)" % max(1, Rede.jogadores_info.size())
	else:
		lb_online.text = "Modo solo"
	if mundo and not mundo.missao.is_empty():
		lb_missao.text = "» %s (%d/%d)" % [mundo.missao.get("nome", ""), mundo.missao_qtd, int(mundo.missao.get("quantidade", 10))]
	if jogador == null:
		return
	jogador.entrada = controles.vetor
	if controles.segurando("atacar"):
		jogador.usar("atacar")
	lb_nome.text = "Nv. %d  %s" % [jogador.nivel, jogador.nome]
	barra_hp.max_value = jogador.hp_max
	barra_hp.value = jogador.hp
	barra_hp.get_node("Texto").text = "%d / %d" % [ceil(jogador.hp), jogador.hp_max]
	barra_mp.max_value = jogador.mp_max
	barra_mp.value = jogador.mp
	barra_mp.get_node("Texto").text = "%d / %d" % [jogador.mp, jogador.mp_max]
	var prox := jogador.xp_proximo()
	barra_xp.max_value = prox
	barra_xp.value = jogador.xp
	barra_xp.get_node("Texto").text = "EXP %d / %d (%.1f%%)" % [jogador.xp, prox, 100.0 * jogador.xp / prox]
	var p := jogador.global_position
	lb_coord.text = "X: %d  Y: %d · %s" % [int(p.x), int(p.z), str(mundo.mapa.get("regiao", ""))]
	if jogador.combo > 1:
		lb_combo.text = "x%d\nCOMBO" % jogador.combo
		lb_combo.modulate.a = clampf(jogador.combo_t, 0.0, 1.0)
	else:
		lb_combo.text = ""
	var nomes := []
	for b in jogador.buffs:
		nomes.append("%.0fs" % b["t"])
	lb_buffs.text = ("Efeitos: " + "  ".join(nomes)) if not nomes.is_empty() else ""
