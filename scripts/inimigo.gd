class_name Inimigo
extends CharacterBody3D
## Monstro. No servidor ele pensa (IA); nos clientes é só um "fantoche" que copia o servidor.
## Os números (vida, dano, velocidade...) vêm de data/monstros/<tipo>.json.

var id := 0
var tipo := ""
var dados: Dictionary = {}
var mundo: Node = null
var fantoche := false
var visual: PersonagemVoxel
var nome := "Monstro"
var nivel := 1
var hp := 40.0
var hp_max := 40.0
var dano := 5.0
var vel := 3.0
var xp := 10
var alcance := 1.3
var visao := 8.0
var recarga := 1.4
var morto := false
var atordoado := 0.0
var golpes := 0
var spawn := Vector3.ZERO
var origem: Dictionary = {}
var agro_peer := -1

var _cd := 0.0
var _golpes_vistos := 0
var _vagar_t := 0.0
var _vagar_dir := Vector3.ZERO
var _alvo_pos := Vector3.ZERO
var _alvo_rot := 0.0
var _barra: MeshInstance3D
var _estrelas: Node3D
var _altura := 2.0

func configurar(t: String, d: Dictionary) -> void:
	tipo = t
	dados = d
	nome = str(d.get("nome", t))
	nivel = int(d.get("nivel", 1))
	hp_max = float(d.get("vida", 40))
	hp = hp_max
	dano = float(d.get("dano", 5))
	vel = float(d.get("velocidade", 3))
	xp = int(d.get("xp", 10))
	alcance = float(d.get("alcance", 1.3))
	visao = float(d.get("visao", 8))
	recarga = float(d.get("recarga", 1.4))
	var skin: Dictionary = Dados.skins.get(str(d.get("skin", "")), {})
	var esc := float(skin.get("escala", 1.0))
	_altura = 1.95 * esc
	add_child(PersonagemVoxel.sombra(0.5 * esc))
	visual = PersonagemVoxel.new()
	add_child(visual)
	visual.construir(skin)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32 * esc
	cap.height = 1.4 * esc
	col.shape = cap
	col.position.y = 0.7 * esc
	add_child(col)
	collision_layer = 4
	collision_mask = 1
	var lb := Label3D.new()
	lb.text = "[%d] %s" % [nivel, nome]
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.font_size = 30
	lb.outline_size = 10
	lb.pixel_size = 0.006
	lb.modulate = Color(1.0, 0.55, 0.45)
	lb.position.y = _altura + 0.35
	add_child(lb)
	var fundo := _quad(Vector2(1.0, 0.12), Color(0, 0, 0, 0.7))
	fundo.position.y = _altura + 0.12
	add_child(fundo)
	_barra = _quad(Vector2(1.0, 0.1), Color(0.9, 0.15, 0.15))
	_barra.position.y = _altura + 0.12
	add_child(_barra)
	_estrelas = Node3D.new()
	_estrelas.position.y = _altura + 0.55
	for k in 3:
		var e := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.12, 0.12, 0.12)
		e.mesh = b
		e.material_override = Dados.mat(Color(1, 0.9, 0.3), true)
		e.position = Vector3(cos(k * TAU / 3) * 0.35, 0, sin(k * TAU / 3) * 0.35)
		_estrelas.add_child(e)
	_estrelas.visible = false
	add_child(_estrelas)
	_cd = randf() * recarga

func _quad(tam: Vector2, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = 1
	mi.material_override = m
	return mi

func _process(delta: float) -> void:
	var f := clampf(hp / max(hp_max, 1.0), 0.0, 1.0)
	_barra.scale.x = max(f, 0.001)
	_barra.position.x = -(1.0 - f) * 0.5
	_estrelas.visible = atordoado > 0.0
	_estrelas.rotation.y += delta * 5.0

func _physics_process(delta: float) -> void:
	if morto:
		return
	if fantoche:
		global_position = global_position.lerp(_alvo_pos, min(1.0, delta * 10.0))
		visual.rotation.y = lerp_angle(visual.rotation.y, _alvo_rot, min(1.0, delta * 10.0))
		return
	_cd -= delta
	if atordoado > 0.0:
		atordoado -= delta
		visual.velocidade_anim = 0.0
		return
	var dir := Vector3.ZERO
	var alvo = null
	if agro_peer != -1 and mundo.jogadores.has(agro_peer):
		var a = mundo.jogadores[agro_peer]
		if not a.morto and a.global_position.distance_to(global_position) < visao * 2.0:
			alvo = a
	if alvo == null:
		alvo = mundo.jogador_mais_proximo(global_position, visao)
	if alvo and global_position.distance_to(spawn) < 18.0:
		var d: Vector3 = alvo.global_position - global_position
		d.y = 0
		if d.length() > alcance:
			dir = d.normalized()
		else:
			_olhar(d)
			if _cd <= 0.0:
				_cd = recarga
				golpes += 1
				visual.atacar()
				mundo.inimigo_ataca(self, alvo, dano)
	else:
		agro_peer = -1
		var volta := spawn - global_position
		volta.y = 0
		if volta.length() > 6.0:
			dir = volta.normalized()
			hp = min(hp_max, hp + hp_max * delta * 0.5)
		else:
			_vagar_t -= delta
			if _vagar_t <= 0.0:
				_vagar_t = randf_range(1.5, 4.0)
				_vagar_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() if randf() < 0.6 else Vector3.ZERO
			dir = _vagar_dir * 0.4
	velocity = dir * vel
	move_and_slide()
	position.y = 0.0
	if dir.length() > 0.05:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(dir.x, dir.z), min(1.0, delta * 10.0))
	visual.velocidade_anim = clampf(Vector2(velocity.x, velocity.z).length() / 3.0, 0.0, 1.2)

func _olhar(d: Vector3) -> void:
	if d.length() > 0.01:
		visual.rotation.y = atan2(d.x, d.z)

## Só o servidor chama.
func levar_dano(valor: float, atord: float, autor: int) -> void:
	if morto:
		return
	hp -= valor
	agro_peer = autor
	if atord > 0.0:
		atordoado = max(atordoado, atord)
	if hp <= 0.0:
		mundo.inimigo_morreu(self, autor)

func receber_estado(pos: Vector3, rot: float, vida: float, vida_max: float, g: int, atord: bool) -> void:
	_alvo_pos = pos
	_alvo_rot = rot
	var mov := Vector2(pos.x - global_position.x, pos.z - global_position.z).length()
	visual.velocidade_anim = clampf(mov * 4.0, 0.0, 1.2)
	hp = vida
	hp_max = vida_max
	atordoado = 1.0 if atord else 0.0
	if g != _golpes_vistos:
		_golpes_vistos = g
		visual.atacar()

func morrer_visual() -> void:
	morto = true
	if mundo and Rede.modo != "servidor":
		mundo.efeito("faisca", global_position + Vector3(0, 0.8, 0), 0.6, Color(0.7, 1.0, 0.4), false)
		mundo.efeito("onda", global_position, 1.2, Color(0.6, 0.9, 0.4), false)
	collision_layer = 0
	visual.caido = true
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.35)
	tw.tween_callback(queue_free)
