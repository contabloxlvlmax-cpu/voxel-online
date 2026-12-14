class_name ControlesToque
extends Control
## Joystick + botões redondos para celular (multitoque). No PC o mouse também funciona.
## Mude posições e tamanhos em _layout(). Os ícones vêm de Icones (scripts/icones.gd).

signal acao(nome: String)

const JOY_R := 85.0
var jogador: Jogador = null
var vetor := Vector2.ZERO
var joy_centro := Vector2.ZERO
var botoes: Array = []
var icones := {"atacar": "espada", "hab1": "estrela", "hab2": "estrela", "hab3": "estrela", "suprema": "estrela", "esquiva": "esquiva", "pocao": "pocao"}
var cores := {"atacar": Color("#ffcf5a"), "hab1": Color("#7aa8ff"), "hab2": Color("#7aa8ff"), "hab3": Color("#7aa8ff"),
	"suprema": Color("#d070ff"), "esquiva": Color("#7ad8ff"), "pocao": Color("#ff5a6a")}
var _joy_toque := -1
var _press := {}
var _tam_anterior := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configurar(j: Jogador) -> void:
	jogador = j
	for k in ["hab1", "hab2", "hab3", "suprema"]:
		var h = j.habilidade(k)
		if h:
			icones[k] = Icones.da_habilidade(h)
			cores[k] = Dados.cor(h.get("cor", "#7aa8ff"))

func _layout() -> void:
	var s := size
	joy_centro = Vector2(165, s.y - 160)
	var c := Vector2(s.x - 130, s.y - 125)
	botoes = [{"nome": "atacar", "pos": c, "r": 66.0}]
	var angulos := {"hab1": 182.0, "hab2": 218.0, "hab3": 254.0, "suprema": 292.0}
	for k in angulos:
		botoes.append({"nome": k, "pos": c + Vector2.from_angle(deg_to_rad(angulos[k])) * 140.0, "r": 48.0 if k == "suprema" else 42.0})
	botoes.append({"nome": "esquiva", "pos": c + Vector2(-250, 62), "r": 36.0})
	botoes.append({"nome": "pocao", "pos": c + Vector2(-212, -150), "r": 32.0})

func segurando(nome: String) -> bool:
	return _press.values().has(nome)

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			for b in botoes:
				if ev.position.distance_to(b["pos"]) <= b["r"] * 1.15:
					_press[ev.index] = b["nome"]
					acao.emit(b["nome"])
					get_viewport().set_input_as_handled()
					return
			if _joy_toque == -1 and ev.position.x < size.x * 0.42 and ev.position.y > size.y * 0.4:
				_joy_toque = ev.index
				_mover_joy(ev.position)
				get_viewport().set_input_as_handled()
		else:
			if ev.index == _joy_toque:
				_joy_toque = -1
				vetor = Vector2.ZERO
			_press.erase(ev.index)
	elif ev is InputEventScreenDrag and ev.index == _joy_toque:
		_mover_joy(ev.position)
		get_viewport().set_input_as_handled()

func _mover_joy(p: Vector2) -> void:
	vetor = (p - joy_centro) / JOY_R
	if vetor.length() > 1.0:
		vetor = vetor.normalized()

func _process(_d: float) -> void:
	if size != _tam_anterior:
		_tam_anterior = size
		_layout()
	queue_redraw()

func _draw() -> void:
	var fonte := ThemeDB.fallback_font
	# joystick com setas
	draw_circle(joy_centro, JOY_R + 4, Color(0, 0, 0, 0.25))
	draw_circle(joy_centro, JOY_R, Color(0.08, 0.1, 0.2, 0.45))
	draw_arc(joy_centro, JOY_R, 0, TAU, 48, Color(1, 1, 1, 0.45), 3.0)
	for a in 4:
		var d := Vector2.from_angle(a * PI * 0.5)
		var l := Vector2(d.y, -d.x)
		var p := joy_centro + d * (JOY_R - 14)
		draw_colored_polygon(PackedVector2Array([p + d * 8, p - d * 4 + l * 8, p - d * 4 - l * 8]), Color(1, 1, 1, 0.55))
	var knob := joy_centro + vetor * JOY_R * 0.7
	draw_circle(knob, 38, Color(0, 0, 0, 0.25))
	draw_circle(knob, 35, Color(0.82, 0.82, 0.88, 0.75))
	draw_circle(knob + Vector2(0, -8), 22, Color(1, 1, 1, 0.25))
	# botões
	for b in botoes:
		var nome: String = b["nome"]
		var p: Vector2 = b["pos"]
		var r: float = b["r"]
		var cor: Color = cores.get(nome, Color(0.5, 0.6, 1.0))
		var apertado := segurando(nome)
		var fundo := cor.darkened(0.72) if nome != "atacar" else Color("#5a1e0a")
		draw_circle(p + Vector2(0, 4), r + 2, Color(0, 0, 0, 0.45))
		draw_circle(p, r, fundo.lightened(0.15 if apertado else 0.0))
		draw_circle(p, r * 0.8, fundo.lightened(0.12))
		draw_circle(p + Vector2(0, -r * 0.3), r * 0.5, Color(1, 1, 1, 0.06))
		Icones.desenhar(self, icones.get(nome, "estrela"), p, r * 0.56, cor)
		draw_arc(p, r, 0, TAU, 56, UI.DOURADO.lightened(0.15), 5.0 if nome == "atacar" else 4.0)
		draw_arc(p, r - 5, 0, TAU, 56, UI.DOURADO.darkened(0.45), 2.0)
		if jogador == null:
			continue
		var resta: float = jogador.recargas.get(nome, 0.0)
		var mx: float = jogador.recargas_max.get(nome, 1.0)
		if resta > 0.05 and nome != "atacar":
			_pizza(p, r - 4, clampf(resta / max(mx, 0.01), 0.0, 1.0))
			var t := ("%d" % ceil(resta)) if resta >= 1.0 else ("%.1f" % resta)
			_texto(fonte, p, t, 26, r)
		elif nome in ["hab1", "hab2", "hab3", "suprema"]:
			var h = jogador.habilidade(nome)
			if h and jogador.mp < float(h.get("custo_mp", 0)):
				draw_circle(p, r - 4, Color(0, 0, 0.35, 0.5))
		if nome == "pocao":
			var q := p + Vector2(r * 0.75, r * 0.7)
			draw_circle(q, 13, Color("#2a1a08"))
			draw_circle(q, 11, UI.DOURADO)
			_texto(fonte, q, str(jogador.pocoes), 15, 13, Color("#2a1a08"))

func _pizza(c: Vector2, r: float, frac: float) -> void:
	var pts := PackedVector2Array([c])
	for i in 33:
		var a := -PI * 0.5 + TAU * frac * float(i) / 32.0
		pts.append(c + Vector2.from_angle(a) * r)
	draw_colored_polygon(pts, Color(0, 0, 0, 0.62))

func _texto(fonte: Font, p: Vector2, texto: String, tam: int, r: float, cor := Color.WHITE) -> void:
	var pos := Vector2(p.x - r, p.y + tam * 0.36)
	if cor == Color.WHITE:
		draw_string_outline(fonte, pos, texto, HORIZONTAL_ALIGNMENT_CENTER, r * 2, tam, 5, Color(0, 0, 0, 0.9))
	draw_string(fonte, pos, texto, HORIZONTAL_ALIGNMENT_CENTER, r * 2, tam, cor)
