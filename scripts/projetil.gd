class_name Projetil
extends Node3D
## Flecha, bola de fogo, martelo, orbe arcano... Se "autor" for nulo, é só visual (projétil de outro jogador).
## O visual vem do campo "visual" da habilidade: fogo, flecha, martelo, arcano, luz (padrão: orbe).

var mundo: Node = null
var autor: Jogador = null
var dir := Vector3.FORWARD
var vel := 16.0
var alcance := 10.0
var tamanho := 0.25
var dano := 0.0
var raio_impacto := 0.0
var perfura := false
var atordoa := 0.0
var cor := Color.WHITE
var visual := "orbe"
var _percorrido := 0.0
var _atingidos := {}
var _corpo: Node3D
var _trilha: CPUParticles3D
var _giro := 0.0

func _ready() -> void:
	if dir.length() > 0.01:
		rotation.y = atan2(dir.x, dir.z)
	if Rede.modo == "servidor":
		return
	_corpo = Node3D.new()
	add_child(_corpo)
	var fx: Efeitos = mundo.fx
	match visual:
		"flecha":
			_bloco(Vector3(0, 0, 0), Vector3(0.05, 0.05, 0.9), Color("#a07040"), false)
			_bloco(Vector3(0, 0, 0.48), Vector3(0.1, 0.1, 0.16), cor, true, fx)
			_bloco(Vector3(0, 0.05, -0.38), Vector3(0.02, 0.1, 0.18), Color.WHITE, false)
			_bloco(Vector3(0.05, 0, -0.38), Vector3(0.1, 0.02, 0.18), Color.WHITE, false)
			_criar_trilha(0.06, 0.25)
		"martelo":
			_bloco(Vector3(0, 0, 0), Vector3(0.07, 0.45, 0.07), Color("#8a6a3a"), false)
			_bloco(Vector3(0, 0.25, 0), Vector3(0.34, 0.22, 0.22), cor, true, fx)
			_criar_trilha(0.12, 0.4)
			_luz(2.5)
		"fogo":
			_esfera(tamanho * 0.75, Color(1.0, 0.95, 0.6), fx)
			_esfera(tamanho * 1.15, cor, fx, 0.55)
			_criar_trilha(0.16, 0.45, true)
			_luz(4.0)
		_:
			_esfera(tamanho * 0.6, Color(1, 1, 1), fx)
			_esfera(tamanho, cor, fx, 0.6)
			_criar_trilha(0.11, 0.35)
			_luz(3.0)

func _bloco(pos: Vector3, t: Vector3, c: Color, brilho: bool, fx: Efeitos = null) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	mi.mesh = b
	mi.material_override = fx.mat_brilho(c, 0.95) if brilho and fx else Dados.mat(c)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corpo.add_child(mi)

func _esfera(r: float, c: Color, fx: Efeitos, alpha := 0.95) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	mi.mesh = s
	mi.material_override = fx.mat_brilho(c, alpha)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corpo.add_child(mi)

func _luz(alcance_luz: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.omni_range = alcance_luz
	l.light_energy = 2.0
	add_child(l)

func _criar_trilha(tam: float, vida: float, fogo := false) -> void:
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = vida
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.6 if not fogo else 1.2
	p.gravity = Vector3(0, 1.5 if fogo else 0.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(tam, tam, tam)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.material = m
	p.mesh = bm
	var g := Gradient.new()
	g.set_color(0, Color(cor.r * 2, cor.g * 2, cor.b * 2, 1))
	g.set_color(1, Color(cor.darkened(0.4), 0))
	if fogo:
		g.add_point(0.4, Color(1.6, 0.5, 0.1, 0.8))
	p.color_ramp = g
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = curva
	add_child(p)
	_trilha = p

## A trilha continua sumindo no mundo depois que o projétil acaba.
func _soltar_trilha() -> void:
	if _trilha and is_instance_valid(_trilha):
		var pos := _trilha.global_position
		remove_child(_trilha)
		mundo.add_child(_trilha)
		_trilha.global_position = pos
		_trilha.emitting = false
		get_tree().create_timer(_trilha.lifetime + 0.1).timeout.connect(_trilha.queue_free)
		_trilha = null

func _acabar(explodiu: bool) -> void:
	if Rede.modo != "servidor":
		if explodiu:
			mundo.efeito("explosao", Vector3(global_position.x, 0.6, global_position.z), max(raio_impacto, 1.0), cor, false)
		else:
			mundo.efeito("impacto", global_position, 0.5, cor, false)
		_soltar_trilha()
	queue_free()

func _process(delta: float) -> void:
	var passo := vel * delta
	global_position += dir * passo
	_percorrido += passo
	if _corpo:
		_giro += delta
		match visual:
			"martelo":
				_corpo.rotation.x += delta * 18.0
			"flecha":
				pass
			_:
				_corpo.rotation.z += delta * 10.0
				_corpo.scale = Vector3.ONE * (1.0 + sin(_giro * 30.0) * 0.12)
	if autor != null and is_instance_valid(autor):
		for i in mundo.inimigos.values():
			if i.morto or _atingidos.has(i.id):
				continue
			var d := Vector2(i.global_position.x - global_position.x, i.global_position.z - global_position.z).length()
			if d < 0.6 + tamanho:
				if raio_impacto > 0.0:
					var chao := Vector3(global_position.x, 0.05, global_position.z)
					mundo.efeito("explosao", chao + Vector3(0, 0.6, 0), raio_impacto, cor)
					mundo.dano_em_area(autor, chao, raio_impacto, dano, atordoa)
					if Rede.modo != "servidor":
						_soltar_trilha()
					queue_free()
					return
				_atingidos[i.id] = true
				mundo.acertar(autor, i, dano, atordoa)
				if not perfura:
					_acabar(false)
					return
	if _percorrido >= alcance:
		if autor == null:
			if Rede.modo != "servidor":
				_soltar_trilha()
			queue_free()
		else:
			_acabar(false)
