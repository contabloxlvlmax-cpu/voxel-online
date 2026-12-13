extends Node3D
## Mundo do jogo: monta o mapa a partir de data/mapas/<mapa>.json (desenhado com letras),
## cria heróis, monstros, efeitos e o HUD.

const OFFSET_CAMERA := Vector3(0, 16.5, 12.5)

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

func _ready() -> void:
	Rede.mundo = self
	mapa = Dados.mapas.get("vila", {})
	if mapa.is_empty() and not Dados.mapas.is_empty():
		mapa = Dados.mapas.values()[0]
	missao = mapa.get("missao", {})
	_ambiente(str(mapa.get("ambiente", "noite")))
	_montar_mapa()
	camera = Camera3D.new()
	camera.fov = 40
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

# ---------- construção do mapa ----------

func _ambiente(tipo: String) -> void:
	var noite := tipo == "noite"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0f1530") if noite else Color("#87b5e8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7a88c8") if noite else Color("#ffffff")
	env.ambient_light_energy = 0.55 if noite else 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -35, 0)
	sol.light_color = Color("#a8b8ff") if noite else Color("#fff1dc")
	sol.light_energy = 0.45 if noite else 1.2
	sol.shadow_enabled = true
	add_child(sol)

func _montar_mapa() -> void:
	var linhas: Array = mapa.get("linhas", [])
	var altura := linhas.size()
	var largura := 0
	for l in linhas:
		largura = max(largura, str(l).length())
	var origem := Vector3(-largura * 0.5, 0, -altura * 0.5)
	var monstros_leg: Dictionary = mapa.get("monstros", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = 4321
	var chao := []
	var flores := []
	for z in altura:
		var linha := str(linhas[z])
		for x in largura:
			var ch := linha[x] if x < linha.length() else "."
			var p := origem + Vector3(x + 0.5, 0, z + 0.5)
			chao.append([p, _cor_chao(ch, rng, x, z)])
			match ch:
				",":
					flores.append(p)
				"T":
					_arvore(p, rng)
				"W":
					_muro(p, rng)
				"H":
					_casa(p, rng)
				"F":
					_fonte(p)
				"L":
					_poste(p)
				"~":
					_solido(p + Vector3(0, 0.5, 0), Vector3(1, 1, 1))
				"R":
					_rocha(p, rng)
				"C":
					_cristal(p, rng)
				"P":
					spawn_jogador = p
				"N":
					_npc(p)
				_:
					if monstros_leg.has(ch):
						spawns_monstros.append({"tipo": monstros_leg[ch], "pos": p})
	_chao_multimesh(chao)
	_flores(flores, rng)
	var chao_col := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	chao_col.add_child(cs)
	add_child(chao_col)
	var w := float(largura)
	var h := float(altura)
	_solido(Vector3(0, 1, origem.z - 0.5), Vector3(w + 2, 2, 1))
	_solido(Vector3(0, 1, -origem.z + 0.5), Vector3(w + 2, 2, 1))
	_solido(Vector3(origem.x - 0.5, 1, 0), Vector3(1, 2, h + 2))
	_solido(Vector3(-origem.x + 0.5, 1, 0), Vector3(1, 2, h + 2))

func _cor_chao(ch: String, rng: RandomNumberGenerator, x: int, z: int) -> Color:
	var j := rng.randf_range(-0.04, 0.04)
	match ch:
		"#", "H", "F", "L", "N", "P":
			var base := Color("#7e8594") if (x + z) % 2 == 0 else Color("#6e7584")
			return base.lightened(j)
		"=":
			return Color("#8a6a44").lightened(j)
		"~":
			return Color("#2f6ab8").lightened(j * 0.5)
		",":
			return Color("#3f7a30").lightened(j)
	return Color("#4f8a3a").lightened(j)

func _chao_multimesh(chao: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 0.4, 1)
	mm.mesh = bm
	mm.instance_count = chao.size()
	for k in chao.size():
		mm.set_instance_transform(k, Transform3D(Basis(), chao[k][0] + Vector3(0, -0.2, 0)))
		mm.set_instance_color(k, chao[k][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mmi.material_override = m
	add_child(mmi)

func _flores(lista: Array, rng: RandomNumberGenerator) -> void:
	var cores := [Color("#e04a5a"), Color("#f0d040"), Color("#7aa0ff"), Color("#f0f0f0")]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, 0.14)
	mm.mesh = bm
	mm.instance_count = lista.size() * 3
	var k := 0
	for p in lista:
		for n in 3:
			var off := Vector3(rng.randf_range(-0.4, 0.4), 0.08, rng.randf_range(-0.4, 0.4))
			mm.set_instance_transform(k, Transform3D(Basis(), p + off))
			mm.set_instance_color(k, cores[rng.randi() % cores.size()])
			k += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	mmi.material_override = m
	add_child(mmi)

func _caixa(pai: Node3D, pos: Vector3, tam: Vector3, cor: Color, brilho := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = Dados.mat(cor, brilho)
	mi.position = pos
	pai.add_child(mi)
	return mi

func _solido(pos: Vector3, tam: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = tam
	cs.shape = bs
	sb.add_child(cs)
	add_child(sb)
	sb.global_position = pos

func _no(p: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	return n

func _arvore(p: Vector3, rng: RandomNumberGenerator) -> void:
	var n := _no(p + Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)))
	n.rotation.y = rng.randf() * TAU
	var esc := rng.randf_range(0.8, 1.25)
	n.scale = Vector3(esc, esc, esc)
	_caixa(n, Vector3(0, 0.45, 0), Vector3(0.3, 0.9, 0.3), Color("#5a3a22"))
	var verde := Color("#2f6a34").lightened(rng.randf_range(-0.1, 0.1))
	if rng.randf() < 0.55:
		var tam := [1.5, 1.1, 0.7, 0.3]
		for k in 4:
			_caixa(n, Vector3(0, 1.0 + k * 0.5, 0), Vector3(tam[k], 0.5, tam[k]), verde.darkened(k * 0.06))
	else:
		_caixa(n, Vector3(0, 1.5, 0), Vector3(1.4, 1.1, 1.4), verde)
		_caixa(n, Vector3(0.35, 2.15, 0.1), Vector3(0.8, 0.5, 0.8), verde.lightened(0.08))
		_caixa(n, Vector3(-0.4, 1.2, -0.3), Vector3(0.7, 0.6, 0.7), verde.darkened(0.08))
	_solido(p + Vector3(0, 1, 0), Vector3(0.5, 2, 0.5))

func _muro(p: Vector3, rng: RandomNumberGenerator) -> void:
	var n := _no(p)
	_caixa(n, Vector3(0, 0.7, 0), Vector3(1, 1.4, 1), Color("#5f6472").lightened(rng.randf_range(-0.06, 0.06)))
	_caixa(n, Vector3(0, 1.5, 0), Vector3(1.06, 0.2, 1.06), Color("#4c505c"))
	_solido(p + Vector3(0, 0.8, 0), Vector3(1, 1.6, 1))

func _casa(p: Vector3, rng: RandomNumberGenerator) -> void:
	var n := _no(p)
	var parede := Color("#e6dcc2")
	var madeira := Color("#5a3a22")
	_caixa(n, Vector3(0, 0.9, 0), Vector3(2.8, 1.8, 2.8), parede)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_caixa(n, Vector3(sx * 1.36, 0.9, sz * 1.36), Vector3(0.18, 1.8, 0.18), madeira)
	_caixa(n, Vector3(0, 1.8, 0), Vector3(2.9, 0.16, 2.9), madeira)
	var tetos := [Color("#b8402e"), Color("#3a5aa8"), Color("#4a8a4a"), Color("#8a4ab0")]
	var cor_teto: Color = tetos[rng.randi() % tetos.size()]
	var teto := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(3.4, 1.3, 3.3)
	teto.mesh = pm
	teto.material_override = Dados.mat(cor_teto)
	teto.position = Vector3(0, 2.52, 0)
	n.add_child(teto)
	_caixa(n, Vector3(0.9, 2.9, -0.6), Vector3(0.35, 0.8, 0.35), Color("#6a6f7c"))
	_caixa(n, Vector3(0, 0.5, 1.41), Vector3(0.6, 1.0, 0.06), madeira)
	var janela := Color("#ffd37a")
	_caixa(n, Vector3(-0.85, 1.1, 1.41), Vector3(0.45, 0.45, 0.06), janela, true)
	_caixa(n, Vector3(0.85, 1.1, 1.41), Vector3(0.45, 0.45, 0.06), janela, true)
	_caixa(n, Vector3(1.41, 1.1, 0), Vector3(0.06, 0.45, 0.45), janela, true)
	_caixa(n, Vector3(-1.41, 1.1, 0), Vector3(0.06, 0.45, 0.45), janela, true)
	_solido(p + Vector3(0, 1, 0), Vector3(3, 2, 3))

func _fonte(p: Vector3) -> void:
	var n := _no(p)
	var base := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.4
	c.bottom_radius = 1.5
	c.height = 0.5
	c.radial_segments = 12
	base.mesh = c
	base.material_override = Dados.mat(Color("#8a90a0"))
	base.position.y = 0.25
	n.add_child(base)
	var agua := MeshInstance3D.new()
	var ca := CylinderMesh.new()
	ca.top_radius = 1.2
	ca.bottom_radius = 1.2
	ca.height = 0.1
	ca.radial_segments = 12
	agua.mesh = ca
	agua.material_override = Dados.mat(Color("#3aa0f0"), true)
	agua.position.y = 0.48
	n.add_child(agua)
	_caixa(n, Vector3(0, 1.0, 0), Vector3(0.4, 1.1, 0.4), Color("#9aa0b0"))
	_caixa(n, Vector3(0, 1.6, 0), Vector3(0.8, 0.15, 0.8), Color("#9aa0b0"))
	_caixa(n, Vector3(0, 1.75, 0), Vector3(0.5, 0.12, 0.5), Color("#7ad8ff"), true)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#7ad8ff")
	luz.omni_range = 6.0
	luz.light_energy = 1.2
	luz.position.y = 1.8
	n.add_child(luz)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 1.5
	cil.height = 1.0
	cs.shape = cil
	sb.add_child(cs)
	n.add_child(sb)
	sb.position.y = 0.5

func _poste(p: Vector3) -> void:
	var n := _no(p)
	_caixa(n, Vector3(0, 1.1, 0), Vector3(0.12, 2.2, 0.12), Color("#2a2a32"))
	_caixa(n, Vector3(0, 2.3, 0), Vector3(0.32, 0.36, 0.32), Color("#ffd27a"), true)
	_caixa(n, Vector3(0, 2.52, 0), Vector3(0.4, 0.08, 0.4), Color("#2a2a32"))
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ffc870")
	luz.omni_range = 6.5
	luz.light_energy = 1.4
	luz.position.y = 2.2
	n.add_child(luz)
	_solido(p + Vector3(0, 1, 0), Vector3(0.3, 2, 0.3))

func _rocha(p: Vector3, rng: RandomNumberGenerator) -> void:
	var n := _no(p)
	_caixa(n, Vector3(0, 0.35, 0), Vector3(0.9, 0.7, 0.8), Color("#7a7f8a"))
	_caixa(n, Vector3(0.25, 0.8, 0.1), Vector3(0.5, 0.4, 0.5), Color("#6a6f7a"))
	n.rotation.y = rng.randf() * TAU
	_solido(p + Vector3(0, 0.5, 0), Vector3(0.9, 1, 0.9))

func _cristal(p: Vector3, rng: RandomNumberGenerator) -> void:
	var n := _no(p)
	var cor := Color("#c070ff")
	_caixa(n, Vector3(0, 0.6, 0), Vector3(0.35, 1.2, 0.35), cor, true).rotation.z = 0.15
	_caixa(n, Vector3(0.3, 0.35, 0.1), Vector3(0.25, 0.7, 0.25), cor.lightened(0.2), true).rotation.z = -0.35
	_caixa(n, Vector3(-0.25, 0.3, -0.15), Vector3(0.2, 0.6, 0.2), cor.darkened(0.1), true).rotation.x = 0.3
	n.rotation.y = rng.randf() * TAU
	_solido(p + Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.7))

func _npc(p: Vector3) -> void:
	var dados: Dictionary = mapa.get("npcs", {}).get("N", {})
	var v := PersonagemVoxel.new()
	add_child(v)
	v.global_position = p
	v.construir(Dados.skins.get(str(dados.get("skin", "")), {}))
	var lb := Label3D.new()
	lb.text = "%s\n!" % dados.get("nome", "NPC")
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.font_size = 34
	lb.outline_size = 12
	lb.pixel_size = 0.006
	lb.modulate = Color(1, 0.85, 0.3)
	lb.position.y = 2.4
	v.add_child(lb)
	_solido(p + Vector3(0, 1, 0), Vector3(0.6, 2, 0.6))
	npcs.append({"no": v, "dados": dados})
