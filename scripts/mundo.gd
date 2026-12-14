extends Node3D
## Mundo do jogo: monta o mapa a partir de data/mapas/<mapa>.json (desenhado com letras),
## cria heróis, monstros, efeitos e o HUD.

## Câmera isométrica em diagonal (45°), como na referência.
const CAM_GIRO := 45.0
const CAM_INCLINACAO := 52.0
const CAM_DISTANCIA := 19.0
var OFFSET_CAMERA := Basis(Vector3.UP, deg_to_rad(CAM_GIRO)) * Vector3(0, sin(deg_to_rad(CAM_INCLINACAO)), cos(deg_to_rad(CAM_INCLINACAO))) * CAM_DISTANCIA

var mapa: Dictionary = {}
var jogador_local: Jogador = null
var jogadores := {}
var inimigos := {}
var spawns_monstros: Array = []
var spawn_jogador := Vector3.ZERO
var npcs: Array = []
var hud: Hud = null
var camera: Camera3D
var missao: Dictionary = {}
var missao_qtd := 0
var _prox_id := 1
var _t_envio := 0.0
var _t_monstros := 0.0
var montador: MontadorMapa
var ouro := 0
var alvo_atual: Inimigo = null
var alvo_t := 0.0
var _vagalumes: CPUParticles3D
var _seta: Node3D
var _seta_rotulo: Label3D
var _tremor := 0.0

func _ready() -> void:
	Rede.mundo = self
	mapa = Dados.mapas.get("vila", {})
	if mapa.is_empty() and not Dados.mapas.is_empty():
		mapa = Dados.mapas.values()[0]
	missao = mapa.get("missao", {})
	_ambiente(str(mapa.get("ambiente", "noite")))
	montador = MontadorMapa.new()
	montador.montar(self, mapa)
	spawn_jogador = montador.spawn_jogador
	spawns_monstros = montador.spawns_monstros
	for p in montador.npcs:
		_npc(p)
	if Rede.modo != "servidor":
		for p in montador.feixes:
			_feixe(p)
		_criar_vagalumes()
		_criar_seta()
	camera = Camera3D.new()
	camera.fov = 36
	add_child(camera)
	camera.position = spawn_jogador + OFFSET_CAMERA
	camera.look_at(spawn_jogador)
	camera.current = true
	if Rede.modo != "servidor":
		hud = Hud.new()
		hud.mundo = self
		add_child(hud)
	var e := Rede.iniciar()
	if e != OK:
		erro_rede("Erro ao iniciar a rede (%s). A porta %d pode estar ocupada." % [error_string(e), Rede.porta_servidor()])
		return
	if multiplayer.is_server():
		for s in spawns_monstros:
			_spawnar_monstro(s)
	match Rede.modo:
		"solo", "host":
			_criar_local()
		"servidor":
			# Economiza CPU (hospedagens grátis têm CPU fraca).
			Engine.max_fps = 30
			Engine.physics_ticks_per_second = 30
			print("Servidor dedicado (WebSocket) rodando na porta %d" % Rede.porta_servidor())
		"cliente":
			if hud:
				hud.aviso("Conectando em %s..." % Rede.ip, 10.0)

func _exit_tree() -> void:
	if Rede.mundo == self:
		Rede.mundo = null

func conectado() -> void:
	_criar_local()
	if hud:
		hud.aviso("Conectado!", 2.0)
	sincronizar_jogadores()

func erro_rede(msg: String) -> void:
	push_warning(msg)
	if Rede.modo == "servidor":
		get_tree().quit(1)
		return
	if hud:
		hud.aviso(msg, 5.0)
	get_tree().create_timer(3.0).timeout.connect(func():
		Rede.encerrar()
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))

func _criar_local() -> void:
	if jogador_local:
		return
	var classe_id := Rede.classe_id if Rede.classe_id != "" else str(Dados.ordem_classes[0])
	jogador_local = _criar_jogador(multiplayer.get_unique_id(), Rede.nome, classe_id, false, Rede.skin_id)
	camera.position = jogador_local.global_position + OFFSET_CAMERA
	if hud:
		hud.ligar(jogador_local)

func _criar_jogador(id: int, nome: String, classe_id: String, remoto: bool, skin_id := "") -> Jogador:
	var j := Jogador.new()
	j.peer_id = id
	j.remoto = remoto
	j.mundo = self
	j.name = "Jogador%d" % id
	add_child(j)
	j.configurar(Dados.classe(classe_id), nome, skin_id)
	j.global_position = spawn_jogador + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.0, 1.0))
	j.alvo_pos = j.global_position
	jogadores[id] = j
	return j

func sincronizar_jogadores() -> void:
	var meu := multiplayer.get_unique_id()
	for id in Rede.jogadores_info:
		if id == meu or jogadores.has(id):
			continue
		var info: Dictionary = Rede.jogadores_info[id]
		_criar_jogador(id, str(info.get("nome", "?")), str(info.get("classe", "")), true, str(info.get("skin", "")))
	for id in jogadores.keys():
		if id != meu and not Rede.jogadores_info.has(id):
			jogadores[id].queue_free()
			jogadores.erase(id)

func estado_remoto(id: int, pos: Vector3, rot: float, anim: float, golpes: int, hp: float, hp_max: float, nivel: int, morto: bool) -> void:
	var j = jogadores.get(id)
	if j == null:
		if not Rede.jogadores_info.has(id):
			return
		sincronizar_jogadores()
		j = jogadores.get(id)
		if j == null:
			return
	j.receber_estado(pos, rot, anim, golpes, hp, hp_max, nivel, morto)

func _process(delta: float) -> void:
	if jogador_local:
		var alvo := jogador_local.global_position + OFFSET_CAMERA
		camera.global_position = camera.global_position.lerp(alvo, min(1.0, delta * 6.0))
		if _tremor > 0.0:
			_tremor = max(0.0, _tremor - delta)
			camera.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _tremor * 0.35
		if _vagalumes:
			_vagalumes.global_position = jogador_local.global_position + Vector3(0, 1.2, 0)
		_atualizar_seta()
		alvo_t -= delta
		if alvo_t <= 0.0 or (alvo_atual and not is_instance_valid(alvo_atual)):
			alvo_atual = null
		_t_envio -= delta
		if _t_envio <= 0.0:
			_t_envio = 1.0 / 15.0
			jogador_local.enviar_estado()
		_checar_npcs()
		if Dados.demo:
			_demo()
	if multiplayer.is_server():
		_t_monstros -= delta
		if _t_monstros <= 0.0:
			_t_monstros = 0.1
			Rede.enviar_monstros(_pacote_monstros())

## Modo de demonstração (--demo): o herói anda e luta sozinho. Útil para testes.
func _demo() -> void:
	var j := jogador_local
	var alvo = inimigo_mais_proximo(j.global_position, 60.0)
	if alvo == null:
		j.entrada = Vector2.ZERO
		return
	var d: Vector3 = alvo.global_position - j.global_position
	j.entrada_mundo = true
	if d.length() > j.alcance * 0.9:
		j.entrada = Vector2(d.x, d.z).normalized()
	else:
		j.entrada = Vector2.ZERO
		j.usar("atacar")
		for k in ["hab1", "hab2", "suprema"]:
			j.usar(k)

# ---------- monstros ----------

func _spawnar_monstro(s: Dictionary) -> void:
	var id := _prox_id
	_prox_id += 1
	var i := _criar_inimigo(id, str(s["tipo"]), false)
	i.global_position = s["pos"]
	i.spawn = s["pos"]
	i.origem = s

func _criar_inimigo(id: int, tipo: String, fantoche: bool) -> Inimigo:
	var i := Inimigo.new()
	i.id = id
	i.mundo = self
	i.fantoche = fantoche
	i.name = "Monstro%d" % id
	add_child(i)
	i.configurar(tipo, Dados.monstros.get(tipo, {}))
	inimigos[id] = i
	return i

func _pacote_monstros() -> Array:
	var l := []
	for id in inimigos:
		var i: Inimigo = inimigos[id]
		if i.morto:
			continue
		l.append([id, i.tipo, i.global_position.x, i.global_position.z, i.visual.rotation.y, i.hp, i.hp_max, i.golpes, i.atordoado > 0.0])
	return l

func receber_monstros(l: Array) -> void:
	if multiplayer.is_server():
		return
	var vistos := {}
	for m in l:
		var id := int(m[0])
		vistos[id] = true
		var i = inimigos.get(id)
		var pos := Vector3(float(m[2]), 0, float(m[3]))
		if i == null:
			i = _criar_inimigo(id, str(m[1]), true)
			i.global_position = pos
		i.receber_estado(pos, float(m[4]), float(m[5]), float(m[6]), int(m[7]), bool(m[8]))
	for id in inimigos.keys():
		if not vistos.has(id):
			var i: Inimigo = inimigos[id]
			inimigos.erase(id)
			i.morrer_visual()

func aplicar_dano_inimigo(id: int, valor: float, atordoa: float, autor: int) -> void:
	var i = inimigos.get(id)
	if i != null and not i.morto:
		i.levar_dano(valor, atordoa, autor)

func inimigo_morreu(i: Inimigo, autor: int) -> void:
	inimigos.erase(i.id)
	Rede.recompensa(autor, i.tipo, i.xp)
	var origem := i.origem
	i.morrer_visual()
	if not origem.is_empty():
		get_tree().create_timer(12.0).timeout.connect(func():
			if is_inside_tree():
				_spawnar_monstro(origem))

func inimigo_ataca(_i: Inimigo, alvo: Jogador, dano: float) -> void:
	Rede.dano_em_jogador(alvo.peer_id, dano)

func dano_local(valor: float) -> void:
	if jogador_local:
		jogador_local.levar_dano(valor)

func abate_local(tipo: String, xp: int) -> void:
	if jogador_local == null:
		return
	jogador_local.ganhar_xp(xp)
	var dm: Dictionary = Dados.monstros.get(tipo, {})
	var ganho := int(dm.get("ouro", max(1, xp / 4))) + randi_range(0, 2)
	ouro += ganho
	numero(jogador_local.global_position + Vector3(0.6, 2.2, 0), "+%d ouro" % ganho, Color(1, 0.85, 0.3))
	efeito("faisca", jogador_local.global_position + Vector3(0, 1.0, 0), 0.6, Color(1, 0.85, 0.2), false)
	if not missao.is_empty() and tipo in missao.get("alvos", []):
		missao_qtd += 1
		if missao_qtd >= int(missao.get("quantidade", 10)):
			missao_qtd = 0
			if hud:
				hud.aviso("Missão completa: %s! +%d XP" % [missao.get("nome", ""), int(missao.get("xp", 0))], 3.0)
			jogador_local.ganhar_xp(int(missao.get("xp", 0)))

# ---------- combate ----------

func inimigo_mais_proximo(pos: Vector3, raio: float):
	var melhor = null
	var md := raio
	for i in inimigos.values():
		if i.morto:
			continue
		var d := Vector2(i.global_position.x - pos.x, i.global_position.z - pos.z).length()
		if d < md:
			md = d
			melhor = i
	return melhor

func jogador_mais_proximo(pos: Vector3, raio: float):
	var melhor = null
	var md := raio
	for j in jogadores.values():
		if j.morto:
			continue
		var d: float = j.global_position.distance_to(pos)
		if d < md:
			md = d
			melhor = j
	return melhor

func dano_em_area(atacante: Jogador, centro: Vector3, raio: float, dano: float, atordoa: float) -> int:
	var n := 0
	for i in inimigos.values():
		if i.morto:
			continue
		if Vector2(i.global_position.x - centro.x, i.global_position.z - centro.z).length() <= raio + 0.35:
			acertar(atacante, i, dano, atordoa)
			n += 1
	return n

func dano_em_linha(atacante: Jogador, ini: Vector3, dir: Vector3, dist: float, largura: float, dano: float, atordoa: float) -> void:
	for i in inimigos.values():
		if i.morto:
			continue
		var rel: Vector3 = i.global_position - ini
		rel.y = 0
		var t := clampf(rel.dot(dir), 0.0, dist)
		if (rel - dir * t).length() <= largura:
			acertar(atacante, i, dano, atordoa)

func acertar(atacante: Jogador, i: Inimigo, dano: float, atordoa: float) -> void:
	var crit := randf() < 0.12
	var v := dano * randf_range(0.9, 1.1) * (1.6 if crit else 1.0)
	numero(i.global_position + Vector3(0, i._altura + 0.2, 0), str(int(round(v))) + ("!" if crit else ""),
		Color(1, 0.8, 0.25) if crit else Color.WHITE, crit)
	if atacante:
		atacante.acertou(v)
		if atacante == jogador_local:
			alvo_atual = i
			alvo_t = 6.0
			if crit:
				_tremor = 0.25
	i.visual.piscar()
	Rede.dano_em_inimigo(i.id, v, atordoa)

func criar_projetil(autor: Jogador, origem: Vector3, dir: Vector3, h: Dictionary, dano: float, cor: Color) -> void:
	var p := Projetil.new()
	p.mundo = self
	p.autor = autor
	p.dir = dir
	p.vel = float(h.get("velocidade", 16))
	p.alcance = float(h.get("alcance", 10))
	p.tamanho = float(h.get("tamanho", 0.25))
	p.dano = dano
	p.raio_impacto = float(h.get("raio_impacto", 0.0))
	p.perfura = bool(h.get("perfura", false))
	p.atordoa = float(h.get("atordoa", 0.0))
	p.cor = cor
	add_child(p)
	p.global_position = origem
	Rede.projetil_visual(origem, dir, p.vel, p.alcance, p.tamanho, cor)

func criar_projetil_visual(origem: Vector3, dir: Vector3, vel: float, alcance: float, tamanho: float, cor: Color) -> void:
	if Rede.modo == "servidor":
		return
	var p := Projetil.new()
	p.mundo = self
	p.dir = dir
	p.vel = vel
	p.alcance = alcance
	p.tamanho = tamanho
	p.cor = cor
	add_child(p)
	p.global_position = origem

# ---------- efeitos ----------

func efeito(tipo: String, pos: Vector3, raio: float, cor: Color, transmitir := true) -> void:
	if transmitir:
		Rede.efeito(tipo, pos, raio, cor)
	if Rede.modo == "servidor":
		return
	match tipo:
		"anel":
			_disco(Vector3(pos.x, 0.06, pos.z), raio, cor, 0.45)
		"corte":
			_disco(pos, raio, Color(cor, 0.7), 0.18)
		"aura":
			_coluna(pos, raio, 2.2, cor, 0.6)
		"coluna":
			_coluna(pos, raio, 6.0, cor, 1.2)
		"faisca":
			_faiscas(pos, cor, 8)

func _mat_efeito(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor, 0.75)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _disco(pos: Vector3, raio: float, cor: Color, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 0.05
	c.radial_segments = 24
	mi.mesh = c
	var m := _mat_efeito(cor)
	mi.material_override = m
	add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3(raio * 0.3, 1, raio * 0.3)
	var tw := create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(raio, 1, raio), dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)

func _coluna(pos: Vector3, raio: float, altura: float, cor: Color, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raio * 0.6
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = 16
	c.cap_top = false
	c.cap_bottom = false
	mi.mesh = c
	var m := _mat_efeito(cor)
	m.albedo_color.a = 0.45
	mi.material_override = m
	add_child(mi)
	mi.global_position = pos + Vector3(0, altura * 0.5, 0)
	var tw := create_tween().set_parallel()
	tw.tween_property(mi, "rotation:y", PI, dur)
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)

func _faiscas(pos: Vector3, cor: Color, n: int) -> void:
	for k in n:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.12, 0.12, 0.12)
		mi.mesh = b
		mi.material_override = Dados.mat(cor, true)
		add_child(mi)
		mi.global_position = pos
		var alvo := pos + Vector3(randf_range(-1, 1), randf_range(0.2, 1.2), randf_range(-1, 1))
		var tw := create_tween().set_parallel()
		tw.tween_property(mi, "global_position", alvo, 0.35)
		tw.tween_property(mi, "scale", Vector3(0.05, 0.05, 0.05), 0.35)
		tw.chain().tween_callback(mi.queue_free)

func numero(pos: Vector3, texto: String, cor: Color, grande := false) -> void:
	if Rede.modo == "servidor":
		return
	var l := Label3D.new()
	l.text = texto
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 64 if grande else 46
	l.outline_size = 14
	l.pixel_size = 0.006
	l.modulate = cor
	add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0, 0)
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "global_position:y", pos.y + 1.2, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)

# ---------- NPCs e chat ----------

func _checar_npcs() -> void:
	if hud == null:
		return
	for n in npcs:
		if jogador_local.global_position.distance_to(n["no"].global_position) < 2.6:
			var fala := str(n["dados"].get("fala", ""))
			if not missao.is_empty():
				fala += "\n\nMissão: %s (%d/%d)" % [missao.get("nome", ""), missao_qtd, int(missao.get("quantidade", 10))]
			hud.mostrar_dialogo(str(n["dados"].get("nome", "NPC")), fala)
			return
	hud.esconder_dialogo()

func receber_chat(quem: String, texto: String) -> void:
	if hud:
		hud.adicionar_chat(quem, texto)

# ---------- ambiente e detalhes visuais ----------

func _ambiente(tipo: String) -> void:
	MontadorMapa.ambiente(self, tipo)

func _feixe(p: Vector3) -> void:
	MontadorMapa.feixe(self, p)

func _criar_vagalumes() -> void:
	var v := CPUParticles3D.new()
	v.amount = 70
	v.lifetime = 5.0
	v.preprocess = 5.0
	v.local_coords = false
	v.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	v.emission_box_extents = Vector3(15, 1.6, 15)
	v.direction = Vector3(0, 1, 0)
	v.spread = 180.0
	v.gravity = Vector3.ZERO
	v.initial_velocity_min = 0.1
	v.initial_velocity_max = 0.45
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = m
	v.mesh = bm
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 0.4, 0.0))
	g.set_color(1, Color(1, 1, 0.4, 0.0))
	g.add_point(0.3, Color(0.85, 1.0, 0.35, 1.0))
	g.add_point(0.7, Color(1.0, 0.95, 0.4, 1.0))
	v.color_ramp = g
	add_child(v)
	_vagalumes = v

## Seta no chão apontando para a missão (com a distância), como na referência.
func _criar_seta() -> void:
	_seta = Node3D.new()
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.55, 0.6, 0.08)
	mi.mesh = pm
	mi.rotation_degrees = Vector3(-90, 0, 0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.85, 0.2)
	mi.material_override = m
	_seta.add_child(mi)
	_seta_rotulo = Label3D.new()
	_seta_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_seta_rotulo.no_depth_test = true
	_seta_rotulo.font_size = 30
	_seta_rotulo.outline_size = 10
	_seta_rotulo.pixel_size = 0.006
	_seta_rotulo.modulate = Color(1.0, 0.9, 0.4)
	add_child(_seta_rotulo)
	add_child(_seta)

func alvo_missao():
	if not missao.is_empty():
		var melhor = null
		var md := 1e9
		for i in inimigos.values():
			if i.morto or not (i.tipo in missao.get("alvos", [])):
				continue
			var d: float = i.global_position.distance_to(jogador_local.global_position)
			if d < md:
				md = d
				melhor = i
		if melhor:
			return melhor.global_position
	if not npcs.is_empty():
		return npcs[0]["no"].global_position
	return null

func _atualizar_seta() -> void:
	if _seta == null:
		return
	var alvo = alvo_missao()
	if alvo == null:
		_seta.visible = false
		_seta_rotulo.visible = false
		return
	var d: Vector3 = alvo - jogador_local.global_position
	d.y = 0
	var dist := d.length()
	var mostrar := dist > 5.0
	_seta.visible = mostrar
	_seta_rotulo.visible = mostrar
	if not mostrar:
		return
	var dir := d.normalized()
	_seta.global_position = jogador_local.global_position + dir * 1.7 + Vector3(0, 0.08, 0)
	_seta.rotation.y = atan2(dir.x, dir.z)
	_seta_rotulo.global_position = jogador_local.global_position + dir * 2.4 + Vector3(0, 0.5, 0)
	_seta_rotulo.text = "%d m" % int(dist)

func _npc(p: Vector3) -> void:
	var dados: Dictionary = mapa.get("npcs", {}).get("N", {})
	var v := PersonagemVoxel.new()
	add_child(v)
	v.global_position = p
	v.rotation.y = deg_to_rad(CAM_GIRO)
	v.construir(Dados.skins.get(str(dados.get("skin", "")), {}))
	var lb := Label3D.new()
	lb.text = "%s\nMissões" % dados.get("nome", "NPC")
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.font_size = 32
	lb.outline_size = 12
	lb.pixel_size = 0.006
	lb.modulate = Color(1, 0.85, 0.3)
	lb.position.y = 2.35
	v.add_child(lb)
	var marca := Label3D.new()
	marca.text = "!"
	marca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marca.no_depth_test = true
	marca.font_size = 90
	marca.outline_size = 16
	marca.pixel_size = 0.006
	marca.modulate = Color(1, 0.8, 0.1)
	marca.position.y = 3.0
	v.add_child(marca)
	var tw := marca.create_tween().set_loops()
	tw.tween_property(marca, "position:y", 3.25, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(marca, "position:y", 3.0, 0.6).set_trans(Tween.TRANS_SINE)
	montador._solido(p + Vector3(0, 1, 0), Vector3(0.6, 2, 0.6))
	npcs.append({"no": v, "dados": dados})
