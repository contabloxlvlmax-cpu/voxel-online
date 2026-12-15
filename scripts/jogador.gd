class_name Jogador
extends CharacterBody3D
## Herói. Com remoto = true é outro jogador da rede (só copia o que chega).

var peer_id := 1
var remoto := false
var mundo: Node = null
var nome := "Herói"
var classe: Dictionary = {}
var skin_usada := ""
var visual: PersonagemVoxel
var rotulo: Label3D

var nivel := 1
var xp := 0
var hp := 100.0
var hp_max := 100.0
var mp := 50.0
var mp_max := 50.0
var dano_base := 10.0
var vel_base := 5.0
var alcance := 1.6
var ataque_tipo := "corpo"
var recarga_ataque := 0.6
var pocoes := 5
var morto := false

var recargas := {"atacar": 0.0, "hab1": 0.0, "hab2": 0.0, "hab3": 0.0, "suprema": 0.0, "esquiva": 0.0, "pocao": 0.0}
var recargas_max := {"atacar": 0.6, "hab1": 1.0, "hab2": 1.0, "hab3": 1.0, "suprema": 1.0, "esquiva": 3.0, "pocao": 6.0}
var buffs: Array = []
var entrada := Vector2.ZERO
var entrada_mundo := false  # true: "entrada" já está em X/Z do mundo (modo demo)
var combo := 0
var combo_t := 0.0
var golpes := 0

var _golpes_vistos := 0
var _investida_t := 0.0
var _investida_vel := Vector3.ZERO
var _investida_total := 0.0
var _salto := false
var _invuln := 0.0
var _t_combate := 0.0
var _stats := {}
var alvo_pos := Vector3.ZERO
var alvo_rot := 0.0

func configurar(c: Dictionary, n: String, skin_id := "") -> void:
	classe = c
	nome = n
	_stats = c.get("stats", {})
	ataque_tipo = str(_stats.get("ataque", "corpo"))
	alcance = float(_stats.get("alcance", 1.6))
	recarga_ataque = float(_stats.get("recarga_ataque", 0.6))
	recargas_max["atacar"] = recarga_ataque
	for k in ["hab1", "hab2", "hab3", "suprema"]:
		var h = habilidade(k)
		if h:
			recargas_max[k] = float(h.get("recarga", 5))
	_recalcular()
	hp = hp_max
	mp = mp_max
	add_child(PersonagemVoxel.sombra(0.55))
	visual = PersonagemVoxel.new()
	add_child(visual)
	if skin_id == "" or not Dados.skins.has(skin_id):
		skin_id = str(c.get("skin", ""))
	skin_usada = skin_id
	visual.construir(Dados.skins.get(skin_id, {}))
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.5
	col.shape = cap
	col.position.y = 0.75
	add_child(col)
	collision_layer = 2
	collision_mask = 1
	rotulo = Label3D.new()
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.font_size = 34
	rotulo.outline_size = 12
	rotulo.pixel_size = 0.006
	rotulo.position.y = 2.25
	rotulo.modulate = Color(0.8, 0.85, 1.0) if remoto else Color(0.85, 1.0, 0.8)
	add_child(rotulo)
	_atualizar_rotulo()

func _recalcular() -> void:
	hp_max = float(_stats.get("vida", 100)) * (1.0 + 0.12 * (nivel - 1))
	mp_max = float(_stats.get("mana", 50)) * (1.0 + 0.06 * (nivel - 1))
	dano_base = float(_stats.get("dano", 10)) * (1.0 + 0.1 * (nivel - 1))
	vel_base = float(_stats.get("velocidade", 5))

func habilidade(chave: String):
	match chave:
		"hab1", "hab2", "hab3":
			var l: Array = classe.get("habilidades", [])
			var i := int(chave.substr(3)) - 1
			return l[i] if i < l.size() else null
		"suprema":
			return classe.get("suprema", null)
	return null

func _physics_process(delta: float) -> void:
	if remoto:
		global_position = global_position.lerp(alvo_pos, min(1.0, delta * 12.0))
		visual.rotation.y = lerp_angle(visual.rotation.y, alvo_rot, min(1.0, delta * 12.0))
		return
	_tick(delta)
	if morto:
		return
	var e := entrada
	var tecl := Input.get_vector("mover_esq", "mover_dir", "mover_cima", "mover_baixo")
	if tecl.length() > 0.1:
		e = tecl
	var dir := Vector3(e.x, 0, e.y)
	if not entrada_mundo and mundo.camera:
		# O joystick segue o ângulo da câmera isométrica.
		var b: Basis = mundo.camera.global_transform.basis
		var direita := Vector3(b.x.x, 0, b.x.z).normalized()
		var frente_cam := Vector3(-b.z.x, 0, -b.z.z).normalized()
		dir = direita * e.x + frente_cam * (-e.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	if _investida_t > 0.0:
		_investida_t -= delta
		velocity = _investida_vel
		if _salto:
			var prog := 1.0 - clampf(_investida_t / max(_investida_total, 0.01), 0.0, 1.0)
			visual.position.y = sin(prog * PI) * 1.8
		if _investida_t <= 0.0:
			visual.position.y = 0.0
			visual.visible = true
	else:
		var v := vel_base * _mult("velocidade")
		velocity = dir * v
	move_and_slide()
	position.y = 0.0
	if dir.length() > 0.1 and visual.ataque_t >= 1.0 and _investida_t <= 0.0:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(dir.x, dir.z), min(1.0, delta * 14.0))
	visual.velocidade_anim = clampf(Vector2(velocity.x, velocity.z).length() / 5.0, 0.0, 1.3)
	for acao in ["atacar", "hab1", "hab2", "hab3", "suprema", "esquiva", "pocao"]:
		if Input.is_action_pressed(acao) if acao == "atacar" else Input.is_action_just_pressed(acao):
			usar(acao)

func _tick(delta: float) -> void:
	for k in recargas:
		recargas[k] = max(0.0, recargas[k] - delta)
	for b in buffs.duplicate():
		b["t"] -= delta
		if b["t"] <= 0.0:
			buffs.erase(b)
	_invuln = max(0.0, _invuln - delta)
	_t_combate = max(0.0, _t_combate - delta)
	combo_t = max(0.0, combo_t - delta)
	if combo_t <= 0.0:
		combo = 0
	if morto:
		return
	mp = min(mp_max, mp + delta * (2.0 + mp_max * 0.02))
	if _t_combate <= 0.0:
		hp = min(hp_max, hp + delta * hp_max * 0.03)

# ---------- ações ----------

func usar(chave: String) -> void:
	if morto or remoto or recargas.get(chave, 0.0) > 0.0:
		return
	match chave:
		"atacar":
			recargas["atacar"] = recarga_ataque / _mult("velocidade")
			_ataque_basico()
			return
		"esquiva":
			recargas["esquiva"] = recargas_max["esquiva"]
			mundo.efeito("rastro", global_position, 3.5, Color(0.7, 0.9, 1.0), true, frente())
			investir(frente(), 3.5, 16.0)
			_invuln = 0.3
			return
		"pocao":
			if pocoes <= 0 or hp >= hp_max:
				return
			pocoes -= 1
			recargas["pocao"] = recargas_max["pocao"]
			curar(hp_max * 0.4)
			mundo.efeito("cura", global_position, 1.0, Color(1, 0.35, 0.4))
			return
	var h = habilidade(chave)
	if h == null:
		return
	var custo := float(h.get("custo_mp", 0))
	if mp < custo:
		if mundo.hud:
			mundo.hud.aviso("Mana insuficiente", 1.2)
		return
	mp -= custo
	recargas[chave] = float(h.get("recarga", 5))
	_t_combate = 4.0
	golpes += 1
	visual.atacar()
	Habilidades.executar(self, h, chave == "suprema")

func _ataque_basico() -> void:
	golpes += 1
	_t_combate = 4.0
	visual.atacar()
	var alvo = mundo.inimigo_mais_proximo(global_position, alcance + (1.5 if ataque_tipo == "corpo" else 0.0))
	if alvo:
		olhar(alvo.global_position - global_position)
	if ataque_tipo == "projetil":
		var cor := Dados.cor(_stats.get("cor_projetil", "#ffffff"))
		mundo.criar_projetil(self, global_position + Vector3(0, 1.0, 0) + frente() * 0.5, frente(),
			{"velocidade": 18.0, "alcance": alcance + 1.0, "tamanho": 0.22, "visual": str(_stats.get("visual_projetil", "orbe"))}, dano_atual(), cor)
	else:
		var centro := global_position + frente() * alcance * 0.55
		mundo.dano_em_area(self, centro, alcance * 0.6, dano_atual(), 0.0)
		mundo.efeito("corte", global_position + frente() * 0.2, alcance * 1.05, Dados.cor(_stats.get("cor_corte", "#ffffff")), true, frente())

## salto = true faz o herói pular em arco; sumir = true esconde o herói no caminho (teleporte).
func investir(d: Vector3, dist: float, vel := 20.0, salto := false, sumir := false) -> void:
	_salto = salto
	_investida_total = dist / vel
	if sumir:
		visual.visible = false
	d.y = 0
	if d.length() < 0.01:
		d = frente()
	d = d.normalized()
	_investida_vel = d * vel
	_investida_t = dist / vel
	visual.rotation.y = atan2(d.x, d.z) if _investida_vel.dot(frente()) >= 0 else visual.rotation.y

func frente() -> Vector3:
	return Vector3(sin(visual.rotation.y), 0, cos(visual.rotation.y))

func olhar(d: Vector3) -> void:
	d.y = 0
	if d.length() > 0.01:
		visual.rotation.y = atan2(d.x, d.z)

func dano_atual() -> float:
	return dano_base * _mult("dano")

func _mult(campo: String) -> float:
	if campo == "reducao":
		var resta := 1.0
		for b in buffs:
			resta *= 1.0 - float(b["dados"].get("reducao", 0.0))
		return 1.0 - resta
	if campo == "roubo_vida":
		var s := 0.0
		for b in buffs:
			s += float(b["dados"].get("roubo_vida", 0.0))
		return s
	var m := 1.0
	for b in buffs:
		m *= float(b["dados"].get(campo, 1.0))
	return m

func adicionar_buff(dados: Dictionary, duracao: float) -> void:
	buffs.append({"dados": dados, "t": duracao})

func acertou(valor: float) -> void:
	combo += 1
	combo_t = 2.5
	_t_combate = 4.0
	var rv := _mult("roubo_vida")
	if rv > 0.0:
		hp = min(hp_max, hp + valor * rv)

func levar_dano(valor: float) -> void:
	if morto or _invuln > 0.0:
		return
	valor *= 1.0 - _mult("reducao")
	hp -= valor
	visual.piscar(Color(1, 0.3, 0.3))
	_t_combate = 5.0
	mundo.numero(global_position + Vector3(0, 2.0, 0), str(int(round(valor))), Color(1, 0.35, 0.3))
	if hp <= 0.0:
		_morrer()

func curar(valor: float) -> void:
	var antes := hp
	hp = min(hp_max, hp + valor)
	if hp - antes >= 1.0:
		mundo.numero(global_position + Vector3(0, 2.1, 0), "+%d" % int(hp - antes), Color(0.4, 1.0, 0.45))

func ganhar_xp(v: int) -> void:
	xp += v
	mundo.numero(global_position + Vector3(0, 2.6, 0), "+%d XP" % v, Color(0.8, 0.6, 1.0))
	while xp >= xp_proximo():
		xp -= xp_proximo()
		nivel += 1
		_recalcular()
		hp = hp_max
		mp = mp_max
		pocoes = max(pocoes, 5)
		mundo.efeito("nivel", global_position, 1.0, Color(1.0, 0.85, 0.3))
		if mundo.hud:
			mundo.hud.aviso("Nível %d!" % nivel, 2.5)
	_atualizar_rotulo()

func xp_proximo() -> int:
	return 60 + 40 * nivel * nivel

func _morrer() -> void:
	morto = true
	hp = 0.0
	visual.caido = true
	buffs.clear()
	if mundo.hud:
		mundo.hud.aviso("Você caiu! Renascendo na vila...", 3.5)
	get_tree().create_timer(4.0).timeout.connect(func():
		if not is_instance_valid(self):
			return
		global_position = mundo.spawn_jogador
		hp = hp_max
		mp = mp_max
		morto = false
		visual.caido = false)

# ---------- rede ----------

func enviar_estado() -> void:
	Rede.enviar_estado(global_position, visual.rotation.y, visual.velocidade_anim, golpes, hp, hp_max, nivel, morto)

func receber_estado(pos: Vector3, rot: float, anim: float, g: int, vida: float, vida_max: float, nv: int, m: bool) -> void:
	alvo_pos = pos
	alvo_rot = rot
	visual.velocidade_anim = anim
	if g != _golpes_vistos:
		_golpes_vistos = g
		visual.atacar()
	hp = vida
	hp_max = vida_max
	morto = m
	visual.caido = m
	if nv != nivel:
		nivel = nv
		_atualizar_rotulo()

func _atualizar_rotulo() -> void:
	if rotulo:
		rotulo.text = "%s\nNv. %d %s" % [nome, nivel, str(classe.get("nome", ""))]
