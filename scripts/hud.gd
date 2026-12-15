class_name Hud
extends CanvasLayer
## Interface durante o jogo, no estilo da referência:
## retrato + vida/mana (topo esquerdo), minimapa + zona + missão (topo direito),
## barra do alvo (topo centro), ouro, botões laterais e de baixo, EXP, avisos, chat e controles.

var mundo: Node = null
var jogador: Jogador = null
var raiz: Control
var controles: ControlesToque
var retrato: Retrato
var lb_nome: Label
var barra_hp: ProgressBar
var barra_mp: ProgressBar
var barra_xp: ProgressBar
var lb_buffs: Label
var lb_zona: Label
var lb_subzona: Label
var minimapa: Minimapa
var moldura: Control
var lb_coord: Label
var lb_tag: Label
var lb_missao: Label
var barra_missao: ProgressBar
var lb_online: Label
var lb_ouro: Label
var painel_alvo: PanelContainer
var lb_alvo: Label
var barra_alvo: ProgressBar
var lb_aviso: Label
var lb_combo: Label
var painel_dialogo: PanelContainer
var lb_dialogo_nome: Label
var lb_dialogo: Label
var lb_chat: Label
var entrada_chat: LineEdit
var janela: PanelContainer
var lb_janela_titulo: Label
var lb_janela: Label
var _aviso_t := 0.0
var _tela_flash: ColorRect
var _chat: Array = []
var _relogio := 20.0 * 60.0 + 55.0

# ---------- peças desenhadas ----------

class Retrato extends Control:
	var tex: Texture2D
	var cor := Color.GRAY
	var nivel := 1
	func _draw() -> void:
		var c := size * 0.5
		var r: float = min(size.x, size.y) * 0.5 - 4
		draw_circle(c, r + 4, Color("#2a1a08"))
		draw_circle(c, r, cor.darkened(0.4))
		if tex:
			draw_texture_rect(tex, Rect2(c - Vector2(r, r) * 0.72, Vector2(r, r) * 1.44), false)
		draw_arc(c, r, 0, TAU, 48, UI.DOURADO, 5.0)
		draw_arc(c, r + 4, 0, TAU, 48, UI.DOURADO.darkened(0.35), 2.0)
		for i in 7:
			var a := PI * 0.6 + i * PI * 0.3 / 6.0
			draw_circle(c + Vector2.from_angle(a) * (r + 5), 5, UI.DOURADO)
			draw_circle(c + Vector2.from_angle(PI - a) * (r + 5), 5, UI.DOURADO)
		var b := c + Vector2(r * 0.72, r * 0.72)
		draw_circle(b, 15, Color("#2a1a08"))
		draw_circle(b, 13, Color("#5a2a9a"))
		var f := ThemeDB.fallback_font
		draw_string(f, b + Vector2(-15, 6), str(nivel), HORIZONTAL_ALIGNMENT_CENTER, 30, 15, Color.WHITE)

class Icone extends Control:
	var nome := "coracao"
	var cor := Color.WHITE
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		Icones.desenhar(self, nome, size * 0.5, min(size.x, size.y) * 0.5, cor)

## Botão quadrado com ícone e nome embaixo (Missões, Mochila, Pets...).
class BotaoIcone extends Button:
	var icone := "mochila"
	var rotulo := ""
	func _init(i: String, r: String) -> void:
		icone = i
		rotulo = r
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(68, 74)
	func _draw() -> void:
		var lado := minf(size.x - 10, 52.0)
		var q := Rect2(Vector2((size.x - lado) * 0.5, 2), Vector2(lado, lado))
		var s := UI.estilo(Color(0.1, 0.08, 0.04, 0.85), UI.DOURADO, 3, 10)
		if button_pressed or is_hovered():
			s.bg_color = Color(0.25, 0.18, 0.08, 0.95)
		draw_style_box(s, q)
		Icones.desenhar(self, icone, q.get_center(), q.size.x * 0.32, Color("#f0c070"))
		var f := ThemeDB.fallback_font
		var y := q.end.y + 15
		draw_string_outline(f, Vector2(-6, y), rotulo, HORIZONTAL_ALIGNMENT_CENTER, size.x + 12, 12, 4, Color.BLACK)
		draw_string(f, Vector2(-6, y), rotulo, HORIZONTAL_ALIGNMENT_CENTER, size.x + 12, 12, Color.WHITE)

# ---------- montagem ----------

func _ready() -> void:
	layer = 10
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = UI.tema()
	add_child(raiz)
	_tela_flash = ColorRect.new()
	_tela_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_flash.color = Color(1, 1, 1, 0)
	raiz.add_child(_tela_flash)
	controles = ControlesToque.new()
	raiz.add_child(controles)
	controles.acao.connect(func(n): if jogador: jogador.usar(n))

	# --- retrato, vida e mana (topo esquerdo)
	retrato = Retrato.new()
	retrato.position = Vector2(10, 6)
	retrato.size = Vector2(96, 96)
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(retrato)
	lb_nome = _rotulo(Vector2(112, 4), "Nv. 1  Herói", 21, UI.DOURADO.lightened(0.35))
	barra_hp = _barra(Vector2(140, 34), Vector2(250, 24), Color("#d8303a"))
	barra_mp = _barra(Vector2(140, 63), Vector2(225, 20), Color("#2f7ae0"))
	_icone("coracao", Vector2(110, 32), 28, Color.WHITE)
	_icone("gota", Vector2(112, 60), 24, Color("#4aa0ff"))
	lb_buffs = _rotulo(Vector2(140, 86), "", 14, Color(1, 0.9, 0.6))

	# --- botões laterais (esquerda)
	var lat := [["pergaminho", "Missões", _abrir_missoes], ["grupo", "Grupo", func(): aviso("Grupos: em breve!", 1.6)], ["chat", "Chat", _abrir_chat]]
	for i in lat.size():
		var b := BotaoIcone.new(lat[i][0], lat[i][1])
		b.position = Vector2(10, 150 + i * 80)
		b.size = Vector2(62, 74)
		b.pressed.connect(lat[i][2])
		raiz.add_child(b)

	# --- topo direito: ouro, menu, zona, minimapa, missão
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	col.offset_right = -10
	col.offset_top = 6
	col.offset_left = -250
	col.add_theme_constant_override("separation", 4)
	raiz.add_child(col)
	var pz := UI.painel()
	col.add_child(pz)
	var vz := VBoxContainer.new()
	vz.add_theme_constant_override("separation", 0)
	pz.add_child(vz)
	lb_zona = UI.rotulo("", 19, Color.WHITE)
	lb_zona.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vz.add_child(lb_zona)
	lb_subzona = UI.rotulo("", 13, Color(0.8, 0.85, 1.0))
	lb_subzona.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vz.add_child(lb_subzona)
	var caixa_mapa := Control.new()
	caixa_mapa.custom_minimum_size = Vector2(250, 158)
	caixa_mapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(caixa_mapa)
	minimapa = Minimapa.new()
	minimapa.position = Vector2(50, 12)
	minimapa.size = Vector2(142, 142)
	caixa_mapa.add_child(minimapa)
	moldura = Minimapa.Moldura.new()
	moldura.position = minimapa.position
	moldura.size = minimapa.size
	caixa_mapa.add_child(moldura)
	for z in [["+", 1.4], ["-", 0.7]]:
		var bz := UI.botao(z[0], Color("#2a1a08"), UI.DOURADO, 18)
		bz.focus_mode = Control.FOCUS_NONE
		bz.size = Vector2(30, 30)
		bz.position = Vector2(200, 22 if z[0] == "+" else 104)
		var fator: float = z[1]
		bz.pressed.connect(func(): minimapa.zoom = clampf(minimapa.zoom * fator, 2.0, 9.0))
		caixa_mapa.add_child(bz)
	lb_coord = UI.rotulo("", 14, Color.WHITE)
	lb_coord.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lb_coord)
	lb_tag = UI.rotulo("", 14, Color(0.6, 1, 0.6))
	lb_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lb_tag)
	var pm := UI.painel()
	col.add_child(pm)
	var vm := VBoxContainer.new()
	pm.add_child(vm)
	lb_missao = UI.rotulo("", 15, Color(1, 0.88, 0.5))
	vm.add_child(lb_missao)
	barra_missao = UI.barra(Color("#e0a030"), 8)
	barra_missao.get_node("Texto").visible = false
	vm.add_child(barra_missao)
	lb_online = UI.rotulo("", 13, Color(0.7, 1, 0.7))
	lb_online.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(lb_online)

	# ouro e menu (à esquerda do bloco da direita)
	var po := UI.painel(Color(0.05, 0.05, 0.1, 0.85))
	po.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	po.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	po.offset_right = -270
	po.offset_top = 8
	raiz.add_child(po)
	var ho := HBoxContainer.new()
	po.add_child(ho)
	var im := Icone.new()
	im.nome = "moeda"
	im.custom_minimum_size = Vector2(22, 22)
	ho.add_child(im)
	lb_ouro = UI.rotulo("0", 18, Color(1, 0.9, 0.5))
	lb_ouro.custom_minimum_size.x = 50
	ho.add_child(lb_ouro)
	var bmenu := BotaoIcone.new("menu", "Sair")
	bmenu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bmenu.offset_right = -400
	bmenu.offset_left = -462
	bmenu.offset_top = 2
	bmenu.offset_bottom = 76
	bmenu.pressed.connect(func():
		Rede.encerrar()
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	raiz.add_child(bmenu)

	# --- barra do alvo (topo centro)
	painel_alvo = UI.painel(Color(0.05, 0.03, 0.03, 0.85), Color("#a83a2a"))
	painel_alvo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	painel_alvo.offset_left = -190
	painel_alvo.offset_right = 110
	painel_alvo.offset_top = 6
	painel_alvo.visible = false
	raiz.add_child(painel_alvo)
	var va := VBoxContainer.new()
	va.add_theme_constant_override("separation", 2)
	painel_alvo.add_child(va)
	lb_alvo = UI.rotulo("", 15, Color(1, 0.75, 0.65))
	lb_alvo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	va.add_child(lb_alvo)
	barra_alvo = UI.barra(Color("#d8303a"), 16)
	va.add_child(barra_alvo)

	# --- botões de baixo + EXP
	var baixo := HBoxContainer.new()
	baixo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	baixo.offset_left = -190
	baixo.offset_right = 190
	baixo.offset_top = -108
	baixo.offset_bottom = -32
	baixo.alignment = BoxContainer.ALIGNMENT_CENTER
	baixo.add_theme_constant_override("separation", 4)
	raiz.add_child(baixo)
	var itens := [["mochila", "Mochila", _abrir_mochila], ["livro", "Habilidades", _abrir_habilidades],
		["estrela", "Talentos", func(): aviso("Talentos: em breve!", 1.6)], ["ferradura", "Montar", func(): aviso("Montarias: em breve!", 1.6)],
		["pata", "Pets", func(): aviso("Pets: em breve!", 1.6)]]
	for it in itens:
		var b := BotaoIcone.new(it[0], it[1])
		b.pressed.connect(it[2])
		baixo.add_child(b)
	barra_xp = UI.barra(Color("#8a3ad8"), 20)
	barra_xp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	barra_xp.offset_left = -250
	barra_xp.offset_right = 250
	barra_xp.offset_top = -28
	barra_xp.offset_bottom = -6
	raiz.add_child(barra_xp)

	# --- avisos e combo
	lb_aviso = UI.rotulo("", 30, UI.DOURADO.lightened(0.25), 10)
	lb_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	lb_aviso.offset_left = -360
	lb_aviso.offset_right = 360
	lb_aviso.offset_top = 150
	lb_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(lb_aviso)
	lb_combo = UI.rotulo("", 26, Color(1, 0.92, 0.6), 8)
	lb_combo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	lb_combo.offset_left = -420
	lb_combo.offset_right = -270
	lb_combo.offset_top = 250
	lb_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(lb_combo)

	# --- diálogo de NPC
	painel_dialogo = UI.painel()
	painel_dialogo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	painel_dialogo.offset_left = -280
	painel_dialogo.offset_right = 280
	painel_dialogo.offset_top = -270
	painel_dialogo.offset_bottom = -120
	painel_dialogo.visible = false
	raiz.add_child(painel_dialogo)
	var vd := VBoxContainer.new()
	painel_dialogo.add_child(vd)
	lb_dialogo_nome = UI.rotulo("", 22, UI.DOURADO)
	vd.add_child(lb_dialogo_nome)
	lb_dialogo = UI.rotulo("", 17)
	lb_dialogo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vd.add_child(lb_dialogo)

	# --- chat
	lb_chat = UI.rotulo("", 15, Color(0.9, 0.95, 1.0))
	lb_chat.position = Vector2(84, 150)
	lb_chat.size = Vector2(420, 150)
	raiz.add_child(lb_chat)
	entrada_chat = LineEdit.new()
	entrada_chat.placeholder_text = "Digite e aperte Enter"
	entrada_chat.position = Vector2(84, 112)
	entrada_chat.size = Vector2(380, 36)
	entrada_chat.visible = false
	entrada_chat.text_submitted.connect(func(t):
		Rede.chat(t)
		entrada_chat.text = ""
		entrada_chat.visible = false)
	raiz.add_child(entrada_chat)

	# --- janela (Mochila / Habilidades / Missões)
	janela = UI.painel()
	janela.mouse_filter = Control.MOUSE_FILTER_STOP
	janela.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	janela.offset_left = -300
	janela.offset_right = 300
	janela.offset_top = -210
	janela.offset_bottom = 210
	janela.visible = false
	raiz.add_child(janela)
	var vj := VBoxContainer.new()
	vj.add_theme_constant_override("separation", 10)
	janela.add_child(vj)
	lb_janela_titulo = UI.rotulo("", 28, UI.DOURADO.lightened(0.2), 8)
	lb_janela_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vj.add_child(lb_janela_titulo)
	var sj := ScrollContainer.new()
	sj.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sj.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vj.add_child(sj)
	lb_janela = UI.rotulo("", 17)
	lb_janela.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb_janela.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sj.add_child(lb_janela)
	var fechar := UI.botao("Fechar", Color("#5a2a2a"), Color.WHITE, 20)
	fechar.pressed.connect(func(): janela.visible = false)
	vj.add_child(fechar)

	if mundo:
		minimapa.mundo = mundo
		minimapa.preparar(mundo.montador)

func _rotulo(pos: Vector2, texto: String, tam: int, cor: Color) -> Label:
	var l := UI.rotulo(texto, tam, cor, 8)
	l.position = pos
	raiz.add_child(l)
	return l

func _barra(pos: Vector2, tam: Vector2, cor: Color) -> ProgressBar:
	var b := UI.barra(cor, int(tam.y))
	b.position = pos
	b.size = tam
	raiz.add_child(b)
	return b

func _icone(nome: String, pos: Vector2, tam: float, cor: Color) -> void:
	var i := Icone.new()
	i.nome = nome
	i.cor = cor
	i.position = pos
	i.size = Vector2(tam, tam)
	raiz.add_child(i)

# ---------- ações ----------

func ligar(j: Jogador) -> void:
	jogador = j
	controles.configurar(j)
	var skin_id := j.skin_usada
	retrato.tex = PersonagemVoxel.retrato(Dados.skins.get(skin_id, {}))
	retrato.cor = Dados.cor(j.classe.get("cor", "#888888"))
	retrato.queue_redraw()

## Clarão rápido na tela (usado pelas supremas).
func flash(cor: Color) -> void:
	_tela_flash.color = Color(cor, 0.22)
	var tw := create_tween()
	tw.tween_property(_tela_flash, "color:a", 0.0, 0.45)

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

func _mostrar_janela(titulo: String, texto: String) -> void:
	lb_janela_titulo.text = titulo
	lb_janela.text = texto
	janela.visible = true

func _abrir_mochila() -> void:
	if jogador == null:
		return
	_mostrar_janela("Mochila", "Ouro: %d\nPoções de vida: %d\n\n(Itens e equipamentos chegam numa próxima versão.)" % [mundo.ouro, jogador.pocoes])

func _abrir_habilidades() -> void:
	if jogador == null:
		return
	var t := ""
	for k in ["hab1", "hab2", "hab3", "suprema"]:
		var h = jogador.habilidade(k)
		if h:
			t += "%s%s\n%s\nMana: %d · Recarga: %ds\n\n" % ["SUPREMA: " if k == "suprema" else "", h.get("nome", ""), h.get("descricao", ""), int(h.get("custo_mp", 0)), int(h.get("recarga", 0))]
	_mostrar_janela("Habilidades · " + str(jogador.classe.get("nome", "")), t)

func _abrir_missoes() -> void:
	var m: Dictionary = mundo.missao
	if m.is_empty():
		_mostrar_janela("Missões", "Nenhuma missão agora.")
		return
	_mostrar_janela("Missões", "%s\n\nDerrote %d monstros nos campos ao sul da vila.\nProgresso: %d/%d\nRecompensa: %d XP\n\nFale com a Mestra Lyra na praça para saber mais." % [m.get("nome", ""), int(m.get("quantidade", 10)), mundo.missao_qtd, int(m.get("quantidade", 10)), int(m.get("xp", 0))])

# ---------- atualização ----------

func _process(delta: float) -> void:
	_aviso_t -= delta
	lb_aviso.modulate.a = clampf(_aviso_t, 0.0, 1.0)
	_relogio += delta
	if Rede.online():
		lb_online.text = "Online · %d jogador(es)" % max(1, Rede.jogadores_info.size())
	else:
		lb_online.text = "Modo solo"
	lb_ouro.text = str(mundo.ouro) if mundo else "0"
	if mundo and not mundo.missao.is_empty():
		var q := int(mundo.missao.get("quantidade", 10))
		lb_missao.text = "» %s  (%d/%d)" % [mundo.missao.get("nome", ""), mundo.missao_qtd, q]
		barra_missao.max_value = q
		barra_missao.value = mundo.missao_qtd
	_atualizar_alvo()
	if jogador == null:
		return
	jogador.entrada = controles.vetor
	if controles.segurando("atacar"):
		jogador.usar("atacar")
	lb_nome.text = "Nv. %d  %s" % [jogador.nivel, jogador.nome]
	retrato.nivel = jogador.nivel
	retrato.queue_redraw()
	barra_hp.max_value = jogador.hp_max
	barra_hp.value = jogador.hp
	barra_hp.get_node("Texto").text = "%d / %d" % [ceil(jogador.hp), jogador.hp_max]
	barra_mp.max_value = jogador.mp_max
	barra_mp.value = jogador.mp
	barra_mp.get_node("Texto").text = "%d / %d" % [jogador.mp, jogador.mp_max]
	var prox := jogador.xp_proximo()
	barra_xp.max_value = prox
	barra_xp.value = jogador.xp
	barra_xp.get_node("Texto").text = "EXP %d / %d (%.2f%%)" % [jogador.xp, prox, 100.0 * jogador.xp / prox]
	var p := jogador.global_position
	var seguro: bool = mundo.montador.zona_segura(p)
	lb_zona.text = str(mundo.mapa.get("nome", "")) if seguro else str(mundo.mapa.get("regiao", ""))
	lb_subzona.text = str(mundo.mapa.get("regiao", "")) if seguro else str(mundo.mapa.get("nome", "")) + " · noite"
	lb_coord.text = "X: %d   Y: %d" % [int(p.x), int(p.z)]
	var minutos := int(_relogio) % (24 * 60)
	lb_tag.text = "%02d:%02d    %s · Nv 1-10" % [minutos / 60, minutos % 60, "SEGURO" if seguro else "PERIGO"]
	lb_tag.add_theme_color_override("font_color", Color(0.6, 1, 0.6) if seguro else Color(1, 0.5, 0.45))
	if jogador.combo > 1:
		lb_combo.text = "x%d\nCOMBO" % jogador.combo
		lb_combo.modulate.a = clampf(jogador.combo_t, 0.0, 1.0)
	else:
		lb_combo.text = ""
	var partes := []
	for b in jogador.buffs:
		partes.append("%.0fs" % b["t"])
	lb_buffs.text = ("Efeitos ativos: " + "  ".join(partes)) if not partes.is_empty() else ""

func _atualizar_alvo() -> void:
	var a = mundo.alvo_atual if mundo else null
	if a == null or not is_instance_valid(a) or a.morto:
		painel_alvo.visible = false
		return
	painel_alvo.visible = true
	var pct: float = 100.0 * a.hp / max(a.hp_max, 1.0)
	lb_alvo.text = "[%d] %s" % [a.nivel, a.nome]
	barra_alvo.max_value = a.hp_max
	barra_alvo.value = a.hp
	barra_alvo.get_node("Texto").text = "%d / %d  (%d%%)" % [ceil(a.hp), a.hp_max, pct]
