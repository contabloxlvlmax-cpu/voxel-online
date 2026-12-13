class_name ControlesToque
extends Control
## Joystick + botões redondos para celular (multitoque). No PC o mouse também funciona.
## Mude posições e tamanhos em _layout().

signal acao(nome: String)

const JOY_R := 85.0
var jogador: Jogador = null
var vetor := Vector2.ZERO
var joy_centro := Vector2.ZERO
var botoes: Array = []
var rotulos := {"atacar": "ATACAR", "hab1": "1", "hab2": "2", "hab3": "3", "suprema": "SUPREMA", "esquiva": "ESQUIVA", "pocao": "POÇÃO"}
var cores := {"atacar": Color("#c8781a"), "hab1": Color("#3a5aa8"), "hab2": Color("#3a5aa8"), "hab3": Color("#3a5aa8"),
	"suprema": Color("#8a3ab8"), "esquiva": Color("#2a7a8a"), "pocao": Color("#a82a3a")}
var _joy_toque := -1
var _press := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var s := size
	joy_centro = Vector2(170, s.y - 165)
	var c := Vector2(s.x - 140, s.y - 140)
	botoes = [{"nome": "atacar", "pos": c, "r": 72.0}]
	var angulos := {"hab1": 180.0, "hab2": 218.0, "hab3": 256.0, "suprema": 294.0}
	for k in angulos:
		botoes.append({"nome": k, "pos": c + Vector2.from_angle(deg_to_rad(angulos[k])) * 148.0, "r": 52.0 if k == "suprema" else 46.0})
	botoes.append({"nome": "esquiva", "pos": c + Vector2(-265, 70), "r": 38.0})
	botoes.append({"nome": "pocao", "pos": c + Vector2(-40, -255), "r": 34.0})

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
			if _joy_toque == -1 and ev.position.x < size.x * 0.42 and ev.position.y > size.y * 0.35:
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

var _tam_anterior := Vector2.ZERO

func _process(_d: float) -> void:
	if size != _tam_anterior:
		_tam_anterior = size
		_layout()
	queue_redraw()

func _draw() -> void:
	var fonte := ThemeDB.fallback_font
	draw_circle(joy_centro, JOY_R, Color(0, 0, 0, 0.3))
	draw_arc(joy_centro, JOY_R, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	for a in 4:
		var d := Vector2.from_angle(a * PI * 0.5)
		draw_circle(joy_centro + d * (JOY_R - 16), 5, Color(1, 1, 1, 0.35))
	draw_circle(joy_centro + vetor * JOY_R * 0.75, 36, Color(0.85, 0.85, 0.92, 0.6))
	for b in botoes:
		var nome: String = b["nome"]
		var p: Vector2 = b["pos"]
		var r: float = b["r"]
		var cor: Color = cores.get(nome, Color(0.3, 0.3, 0.4))
		if segurando(nome):
			cor = cor.lightened(0.3)
		draw_circle(p, r, Color(0.04, 0.05, 0.12, 0.8))
		draw_circle(p, r - 5, cor)
		draw_circle(p + Vector2(0, -r * 0.25), r * 0.55, Color(1, 1, 1, 0.08))
		draw_arc(p, r, 0, TAU, 48, Color(0.95, 0.75, 0.3), 4.0)
		var tam := 15 if r < 50 else 17
		var texto: String = rotulos.get(nome, nome)
		if nome == "pocao" and jogador:
			texto = "x%d" % jogador.pocoes
		if jogador:
			var resta: float = jogador.recargas.get(nome, 0.0)
			var mx: float = jogador.recargas_max.get(nome, 1.0)
			if resta > 0.05 and nome != "atacar":
				_pizza(p, r - 5, clampf(resta / max(mx, 0.01), 0.0, 1.0))
				texto = ("%d" % ceil(resta)) if resta >= 1.0 else ("%.1f" % resta)
				tam = 26
			if nome != "atacar" and nome != "esquiva" and nome != "pocao":
				var h = jogador.habilidade(nome)
				if h and jogador.mp < float(h.get("custo_mp", 0)):
					draw_circle(p, r - 5, Color(0, 0, 0.3, 0.45))
		_texto(fonte, p, texto, tam, r)

func _pizza(c: Vector2, r: float, frac: float) -> void:
	var pts := PackedVector2Array([c])
	var passos := 32
	for i in passos + 1:
		var a := -PI * 0.5 + TAU * frac * float(i) / passos
		pts.append(c + Vector2.from_angle(a) * r)
	if pts.size() >= 3:
		draw_colored_polygon(pts, Color(0, 0, 0, 0.6))

func _texto(fonte: Font, p: Vector2, texto: String, tam: int, r: float) -> void:
	var linhas := texto.split("\n")
	var y0 := p.y - (linhas.size() - 1) * tam * 0.5 + tam * 0.35
	for i in linhas.size():
		var pos := Vector2(p.x - r, y0 + i * tam)
		draw_string_outline(fonte, pos, linhas[i], HORIZONTAL_ALIGNMENT_CENTER, r * 2, tam, 5, Color(0, 0, 0, 0.9))
		draw_string(fonte, pos, linhas[i], HORIZONTAL_ALIGNMENT_CENTER, r * 2, tam, Color.WHITE)
