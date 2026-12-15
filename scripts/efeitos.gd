class_name Efeitos
extends Node3D
## Efeitos visuais das habilidades. Cada habilidade escolhe um pelo campo "efeito" no JSON da classe.
## Efeitos disponíveis:
##   corte, giro, onda, explosao, gelo, chuva, chuva_flechas, salto, rastro, teleporte,
##   cura, aura, escudo, milagre, cortes, impacto, faisca, nivel
## Para criar um efeito novo: adicione um "match" em tocar() e uma função que monte as peças.

var mundo: Node = null
var _mats := {}

## dir = direção (para cortes e rastros); dur = duração (para auras); alvo = nó a seguir.
func tocar(tipo: String, pos: Vector3, raio: float, cor: Color, dir := Vector3.ZERO, dur := 0.0, alvo: Node3D = null) -> void:
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = Vector3(dir.x, 0, dir.z).normalized()
	match tipo:
		"corte":
			_arco(pos + Vector3(0, 0.9, 0), dir, raio, cor, 150.0, 0.22, randf() < 0.5)
		"giro":
			_arco(pos + Vector3(0, 0.7, 0), dir, raio, cor, 360.0, 0.35, false)
			_arco(pos + Vector3(0, 1.0, 0), -dir, raio * 0.8, cor.lightened(0.3), 360.0, 0.3, true)
			_onda(pos, raio, cor, 0.4)
			_burst(pos + Vector3(0, 0.6, 0), cor, 18, 5.0, 0.5, 0.12)
			_flash_luz(pos, cor, raio * 2.0, 3.0)
		"onda":
			_onda(pos, raio, cor, 0.5)
			_onda(pos, raio * 0.6, Color.WHITE, 0.3)
			_disco(pos, raio, cor, 0.35)
			_burst(pos + Vector3(0, 0.3, 0), cor, 20, 6.0, 0.6, 0.1)
			_poeira(pos, raio)
			_flash_luz(pos, cor, raio * 2.5, 4.0)
		"explosao":
			_esfera(pos, raio * 0.9, cor.lightened(0.3), 0.35)
			_esfera(pos, raio * 0.5, Color(1, 1, 0.8), 0.2)
			_onda(Vector3(pos.x, 0.05, pos.z), raio * 1.2, cor, 0.45)
			_burst(pos, cor, 26, 7.0, 0.7, 0.14)
			_burst(pos, Color(0.25, 0.22, 0.2), 10, 3.0, 1.0, 0.2, false)
			_flash_luz(pos, cor, raio * 3.0, 6.0)
			_tremer(0.18)
		"gelo":
			_gelo(pos, raio, cor)
		"chuva":
			_chuva(pos, raio, cor, false)
		"chuva_flechas":
			_chuva(pos, raio, cor, true)
		"salto":
			_onda(pos, raio, cor, 0.5)
			_onda(pos, raio * 1.4, cor.darkened(0.2), 0.7)
			_rachaduras(pos, raio, cor)
			_poeira(pos, raio)
			_burst(pos + Vector3(0, 0.3, 0), Color(0.55, 0.45, 0.35), 18, 6.0, 0.8, 0.16, false)
			_flash_luz(pos, cor, raio * 2.5, 5.0)
			_tremer(0.3)
		"rastro":
			_rastro(pos, dir, raio, cor)
		"teleporte":
			_coluna(pos, 0.9, 2.6, cor, 0.45)
			_burst(pos + Vector3(0, 1.0, 0), cor, 22, 4.0, 0.6, 0.1)
			_onda(pos, 1.4, cor, 0.35)
		"cura":
			_coluna(pos, 1.0, 3.0, cor, 0.8)
			_subindo(pos, cor, 24, 1.2, 1.0)
			_cruzes(pos, cor)
			_onda(pos, 1.8, cor, 0.6)
			_flash_luz(pos + Vector3(0, 1, 0), cor, 5.0, 3.0)
		"aura":
			_aura(alvo, pos, cor, max(dur, 1.0))
			_onda(pos, 2.2, cor, 0.45)
			_subindo(pos, cor, 20, 1.0, 0.9)
			_flash_luz(pos + Vector3(0, 1, 0), cor, 5.0, 3.0)
		"escudo":
			_escudo(alvo, pos, cor, max(dur, 1.0))
			_onda(pos, 1.8, cor, 0.4)
		"milagre":
			_coluna(pos, raio * 0.5, 12.0, Color(1, 0.95, 0.7), 1.2)
			_onda(pos, raio, cor, 0.7)
			_onda(pos, raio * 0.6, Color.WHITE, 0.5)
			_subindo(pos, cor, 40, raio * 0.7, 1.4)
			_cruzes(pos, cor)
			_flash_luz(pos + Vector3(0, 2, 0), cor, raio * 3.0, 8.0)
			_tremer(0.25)
		"cortes":
			for k in 7:
				var a := randf() * TAU
				var d := Vector3(cos(a), 0, sin(a))
				var p := pos + d * randf_range(0.3, raio * 0.6)
				_arco(p + Vector3(0, randf_range(0.4, 1.4), 0), d.rotated(Vector3.UP, PI * 0.5), raio * 0.55, cor, 140.0, 0.18, randf() < 0.5, randf_range(-0.8, 0.8))
			_burst(pos + Vector3(0, 0.8, 0), cor, 14, 5.0, 0.4, 0.1)
		"impacto":
			_burst(pos, cor, 7, 4.0, 0.3, 0.09)
			_esfera(pos, 0.35, Color(1, 1, 1), 0.1)
		"faisca":
			_burst(pos, cor, 10, 3.5, 0.4, 0.1)
		"nivel":
			_coluna(pos, 1.0, 7.0, cor, 1.4)
			_onda(pos, 3.0, cor, 0.8)
			_subindo(pos, cor, 40, 1.4, 1.5)
			_flash_luz(pos + Vector3(0, 2, 0), cor, 8.0, 6.0)
		_:
			_onda(pos, raio, cor, 0.45)

# ---------- materiais ----------

## Material que brilha (soma luz). Cores acima de 1 fazem o "glow" aparecer.
func mat_brilho(cor: Color, alpha := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = Color(cor.r * 1.6, cor.g * 1.6, cor.b * 1.6, alpha)
	return m

func _mat_vertices() -> StandardMaterial3D:
	if _mats.has("v"):
		return _mats["v"]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["v"] = m
	return m

func _sumir(no: Node3D, mat: StandardMaterial3D, dur: float, escala_final := Vector3.ZERO) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
	if escala_final != Vector3.ZERO:
		tw.tween_property(no, "scale", escala_final, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.chain().tween_callback(no.queue_free)

# ---------- peças ----------

## Arco de corte (lâmina luminosa varrendo). graus = abertura; giro_z inclina o arco.
func _arco(pos: Vector3, dir: Vector3, raio: float, cor: Color, graus: float, dur: float, inverte: bool, giro_z := 0.0) -> void:
	var seg := 20
	var abert := deg_to_rad(graus)
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for i in seg:
		var t0 := float(i) / seg
		var t1 := float(i + 1) / seg
		var a0 := -abert * 0.5 + abert * t0
		var a1 := -abert * 0.5 + abert * t1
		var i0 := Vector3(sin(a0), 0, cos(a0)) * raio * 0.55
		var o0 := Vector3(sin(a0), 0, cos(a0)) * raio
		var i1 := Vector3(sin(a1), 0, cos(a1)) * raio * 0.55
		var o1 := Vector3(sin(a1), 0, cos(a1)) * raio
		var k0 := Color(cor.r * 1.8, cor.g * 1.8, cor.b * 1.8, t0 * t0)
		var k1 := Color(cor.r * 1.8, cor.g * 1.8, cor.b * 1.8, t1 * t1)
		var b0 := Color(1.6, 1.6, 1.6, t0 * t0)
		var b1 := Color(1.6, 1.6, 1.6, t1 * t1)
		v.append_array([i0, o0, o1, i0, o1, i1])
		c.append_array([k0, b0, b1, k0, b1, k1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var m := _mat_vertices().duplicate()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	var base := atan2(dir.x, dir.z)
	var lado := -1.0 if inverte else 1.0
	mi.rotation = Vector3(0, base - lado * abert * 0.5, giro_z)
	mi.scale = Vector3(lado, 1, 1)
	var tw := create_tween().set_parallel()
	tw.tween_property(mi, "rotation:y", base + lado * abert * 0.5, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, dur).set_delay(dur * 0.5)
	tw.chain().tween_callback(mi.queue_free)

## Onda de choque: anel que se abre no chão.
func _onda(pos: Vector3, raio: float, cor: Color, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.82
	t.outer_radius = 1.0
	t.rings = 32
	t.ring_segments = 4
	mi.mesh = t
	var m := mat_brilho(cor, 0.9)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(pos.x, 0.12, pos.z)
	mi.scale = Vector3(0.2, 0.6, 0.2)
	_sumir(mi, m, dur, Vector3(raio, 0.15, raio))

func _disco(pos: Vector3, raio: float, cor: Color, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 0.02
	c.radial_segments = 24
	mi.mesh = c
	var m := mat_brilho(cor, 0.28)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(pos.x, 0.08, pos.z)
	mi.scale = Vector3(raio * 0.2, 1, raio * 0.2)
	_sumir(mi, m, dur, Vector3(raio, 1, raio))

func _esfera(pos: Vector3, raio: float, cor: Color, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	var m := mat_brilho(cor, 0.8)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * raio * 0.3
	_sumir(mi, m, dur, Vector3.ONE * raio)

func _coluna(pos: Vector3, raio: float, altura: float, cor: Color, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raio * 0.7
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = 16
	c.cap_top = false
	c.cap_bottom = false
	mi.mesh = c
	var m := mat_brilho(cor, 0.55)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3(0, altura * 0.5, 0)
	mi.scale = Vector3(0.3, 1, 0.3)
	var tw := create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(1, 1, 1), dur * 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "rotation:y", PI, dur)
	tw.tween_property(m, "albedo_color:a", 0.0, dur * 0.7).set_delay(dur * 0.3)
	tw.chain().tween_callback(mi.queue_free)

## Explosão de partículas (cubinhos brilhantes). brilho=false para poeira/pedras.
func _burst(pos: Vector3, cor: Color, n: int, vel: float, vida: float, tam: float, brilho := true, gravidade := -9.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = vida
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = vel * 0.4
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, gravidade, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var bm := BoxMesh.new()
	bm.size = Vector3(tam, tam, tam)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if brilho:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.material = m
	p.mesh = bm
	var g := Gradient.new()
	var forte := Color(cor.r * 1.8, cor.g * 1.8, cor.b * 1.8, 1) if brilho else cor
	g.set_color(0, Color(1.8, 1.8, 1.8, 1) if brilho else cor)
	g.set_color(1, Color(forte, 0))
	g.add_point(0.25, forte)
	p.color_ramp = g
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = curva
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(vida + 0.2).timeout.connect(p.queue_free)

## Partículas subindo devagar (cura, aura, nível).
func _subindo(pos: Vector3, cor: Color, n: int, raio: float, vida: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.6
	p.amount = n
	p.lifetime = vida
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = raio
	p.emission_ring_inner_radius = raio * 0.3
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 15.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3.ZERO
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1, 0.1, 0.1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.material = m
	p.mesh = bm
	var g := Gradient.new()
	g.set_color(0, Color(cor.r * 2, cor.g * 2, cor.b * 2, 1))
	g.set_color(1, Color(cor, 0))
	p.color_ramp = g
	add_child(p)
	p.global_position = pos + Vector3(0, 0.2, 0)
	p.emitting = true
	get_tree().create_timer(vida + 0.3).timeout.connect(p.queue_free)

func _poeira(pos: Vector3, raio: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 16
	p.lifetime = 0.8
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = raio * 0.5
	p.emission_ring_inner_radius = 0.2
	p.emission_ring_height = 0.1
	p.direction = Vector3(0, 0.3, 0)
	p.spread = 180.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, 0.5, 0)
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.22, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = m
	p.mesh = bm
	var g := Gradient.new()
	g.set_color(0, Color(0.6, 0.55, 0.5, 0.6))
	g.set_color(1, Color(0.5, 0.48, 0.45, 0.0))
	p.color_ramp = g
	add_child(p)
	p.global_position = pos + Vector3(0, 0.15, 0)
	p.emitting = true
	get_tree().create_timer(1.1).timeout.connect(p.queue_free)

func _flash_luz(pos: Vector3, cor: Color, alcance: float, energia: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.omni_range = alcance
	l.light_energy = energia
	l.shadow_enabled = false
	add_child(l)
	l.global_position = pos + Vector3(0, 1.0, 0)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(l.queue_free)

func _tremer(forca: float) -> void:
	if mundo and "_tremor" in mundo:
		mundo._tremor = max(mundo._tremor, forca)

## Cristais de gelo surgindo do chão em anel e estilhaçando.
func _gelo(pos: Vector3, raio: float, cor: Color) -> void:
	_onda(pos, raio, cor, 0.5)
	_disco(pos, raio, Color(0.7, 0.9, 1.0), 0.8)
	var m := mat_brilho(cor.lightened(0.2), 0.85)
	var n := 14
	for i in n:
		var a := TAU * i / n + randf() * 0.2
		for anel in [0.45, 0.85]:
			var d: Vector3 = Vector3(cos(a + anel), 0, sin(a + anel)) * raio * anel
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			var h: float = randf_range(0.6, 1.4) * (1.2 - anel * 0.4)
			b.size = Vector3(0.22, h, 0.22)
			mi.mesh = b
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			mi.global_position = pos + d
			mi.rotation = Vector3(randf_range(-0.4, 0.4), randf() * TAU, randf_range(-0.4, 0.4))
			mi.scale = Vector3(1, 0.01, 1)
			var tw := create_tween()
			tw.tween_property(mi, "scale", Vector3.ONE, 0.12 + anel * 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			tw.tween_interval(0.55)
			tw.tween_property(mi, "scale", Vector3(1.4, 0.01, 1.4), 0.18)
			tw.tween_callback(mi.queue_free)
	get_tree().create_timer(0.75).timeout.connect(func():
		if is_inside_tree():
			_burst(pos + Vector3(0, 0.5, 0), cor, 26, 5.0, 0.6, 0.12))
	_flash_luz(pos, cor, raio * 2.5, 4.0)

## Coisas caindo do céu na área (meteoros arcanos ou flechas).
func _chuva(pos: Vector3, raio: float, cor: Color, flechas: bool) -> void:
	_disco(pos, raio, cor, 0.9)
	var n := 9 if flechas else 6
	for i in n:
		var atraso := randf_range(0.0, 0.35)
		var alvo := pos + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).limit_length(1.0) * raio * 0.8
		get_tree().create_timer(atraso).timeout.connect(func():
			if not is_inside_tree():
				return
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.06, 1.1, 0.06) if flechas else Vector3(0.4, 0.9, 0.4)
			mi.mesh = b
			mi.material_override = mat_brilho(cor, 0.95)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			var inicio := alvo + Vector3(-1.5, 9.0, -1.5)
			mi.global_position = inicio
			mi.rotation = Vector3(0.17, 0, -0.17)
			var tw := create_tween()
			tw.tween_property(mi, "global_position", alvo + Vector3(0, 0.4, 0), 0.25).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				mi.queue_free()
				_onda(alvo, 1.1 if flechas else 1.8, cor, 0.3)
				_burst(alvo + Vector3(0, 0.2, 0), cor, 6 if flechas else 12, 3.5, 0.35, 0.09)
				if not flechas:
					_flash_luz(alvo, cor, 3.5, 1.4)
					_tremer(0.08)))

## Rachaduras no chão (salto do Berserker).
func _rachaduras(pos: Vector3, raio: float, cor: Color) -> void:
	var m := mat_brilho(cor, 0.9)
	for i in 7:
		var a := TAU * i / 7.0 + randf() * 0.4
		var comp := raio * randf_range(0.6, 1.0)
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.08, 0.03, comp)
		mi.mesh = b
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = pos + Vector3(sin(a), 0, cos(a)) * comp * 0.5 + Vector3(0, 0.07, 0)
		mi.rotation.y = a
	get_tree().create_timer(0.05).timeout.connect(func(): _sumir_grupo(m, 0.9))

func _sumir_grupo(m: StandardMaterial3D, dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.tween_callback(func():
		for c in get_children():
			if c is MeshInstance3D and c.material_override == m:
				c.queue_free())

## Rastro de investida: faixa luminosa no caminho + "fantasmas" + poeira.
func _rastro(pos: Vector3, dir: Vector3, dist: float, cor: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.7, 1.4, dist)
	mi.mesh = b
	var m := mat_brilho(cor, 0.45)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + dir * dist * 0.5 + Vector3(0, 0.8, 0)
	mi.rotation.y = atan2(dir.x, dir.z)
	_sumir(mi, m, 0.4, Vector3(0.05, 0.6, 1.0))
	for k in 4:
		var t := (k + 1) / 5.0
		_burst(pos + dir * dist * t + Vector3(0, 0.6, 0), cor, 5, 2.5, 0.4, 0.09)
	_poeira(pos, 1.2)

## Aura que acompanha o herói durante o efeito (anéis girando + brilho).
func _aura(alvo: Node3D, pos: Vector3, cor: Color, dur: float) -> void:
	var no := Node3D.new()
	if alvo and is_instance_valid(alvo):
		alvo.add_child(no)
	else:
		add_child(no)
		no.global_position = pos
	var m := mat_brilho(cor, 0.55)
	for k in 2:
		var mi := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.75
		t.outer_radius = 0.85
		t.rings = 24
		t.ring_segments = 3
		mi.mesh = t
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = 0.3 + k * 0.9
		mi.rotation.x = 0.25 * (1 if k == 0 else -1)
		no.add_child(mi)
	var p := CPUParticles3D.new()
	p.amount = 16
	p.lifetime = 0.9
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.7
	p.emission_ring_inner_radius = 0.5
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 10.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.4
	p.gravity = Vector3.ZERO
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, 0.09)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.vertex_color_use_as_albedo = true
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.material = pm
	p.mesh = bm
	var g := Gradient.new()
	g.set_color(0, Color(cor.r * 2, cor.g * 2, cor.b * 2, 1))
	g.set_color(1, Color(cor, 0))
	p.color_ramp = g
	no.add_child(p)
	var tw := create_tween().set_loops(int(ceil(dur / 1.0)))
	tw.tween_property(no, "rotation:y", TAU, 1.0).from(0.0)
	get_tree().create_timer(dur).timeout.connect(func():
		if is_instance_valid(no):
			p.emitting = false
			var t2 := create_tween()
			t2.tween_property(m, "albedo_color:a", 0.0, 0.3)
			t2.tween_callback(no.queue_free))

## Domo de escudo em volta do herói.
func _escudo(alvo: Node3D, pos: Vector3, cor: Color, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.1
	s.height = 2.2
	s.radial_segments = 16
	s.rings = 8
	mi.mesh = s
	var m := mat_brilho(cor, 0.22)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if alvo and is_instance_valid(alvo):
		alvo.add_child(mi)
		mi.position = Vector3(0, 0.95, 0)
	else:
		add_child(mi)
		mi.global_position = pos + Vector3(0, 0.95, 0)
	mi.scale = Vector3.ONE * 0.2
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(max(dur - 0.5, 0.1))
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.tween_callback(mi.queue_free)
	_aura(alvo, pos, cor, dur)

## Cruzes de luz subindo (cura).
func _cruzes(pos: Vector3, cor: Color) -> void:
	for i in 4:
		var no := Node3D.new()
		add_child(no)
		var a := TAU * i / 4.0
		no.global_position = pos + Vector3(cos(a), 0.6, sin(a)) * 0.9
		var m := mat_brilho(cor, 0.95)
		for t in [Vector3(0.1, 0.4, 0.1), Vector3(0.36, 0.1, 0.1)]:
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = t
			mi.mesh = b
			mi.material_override = m
			no.add_child(mi)
		var tw := create_tween().set_parallel()
		tw.tween_property(no, "global_position:y", 2.6, 1.0).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "albedo_color:a", 0.0, 1.0).set_delay(0.3)
		tw.chain().tween_callback(no.queue_free)
