extends Node3D
## Tela "Escolha sua classe": lista de classes, herói girando no pedestal,
## habilidades, suprema e atributos. Tudo lido de data/classes/*.json.

var heroi: PersonagemVoxel
var classe_id := ""
var skin_id := ""
var skins_classe: Array = []
var lb_skin: Label
var _girar := 0.0
var _arrastando := false
var lista: VBoxContainer
var cartoes := {}
var lb_nome: Label
var lb_sub: Label
var lb_desc: Label
var caixa_hab: HBoxContainer
var lb_hab_desc: Label
var lb_sup_nome: Label
var lb_sup_desc: Label
var barras := {}

func _ready() -> void:
	_cenario()
	heroi = PersonagemVoxel.new()
	add_child(heroi)
	heroi.position = Vector3(0, 0.62, 0)
	_interface()
	var inicial := Rede.classe_id if Dados.classes.has(Rede.classe_id) else str(Dados.ordem_classes[0])
	selecionar(inicial)

func _process(delta: float) -> void:
	_girar += delta
	if not _arrastando:
		heroi.rotation.y = lerp_angle(heroi.rotation.y, sin(_girar * 0.7) * 0.6, min(1.0, delta * 3.0))
	heroi.velocidade_anim = 0.0

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var w := get_viewport().get_visible_rect().size.x
		_arrastando = ev.pressed and ev.position.x > w * 0.3 and ev.position.x < w * 0.66
	elif ev is InputEventScreenDrag and _arrastando:
		heroi.rotation.y += ev.relative.x * 0.012

func selecionar(id: String) -> void:
	classe_id = id
	var c: Dictionary = Dados.classes[id]
	skins_classe = []
	for s in c.get("skins", [c.get("skin", "")]):
		if Dados.skins.has(str(s)):
			skins_classe.append(str(s))
	var escolhida: String = Rede.skin_id if Rede.skin_id in skins_classe else (skins_classe[0] if not skins_classe.is_empty() else "")
	_mostrar_skin(escolhida)
	heroi.rotation.y = 0.0
	_girar = 0.0
	heroi.atacar()
	for k in cartoes:
		cartoes[k].add_theme_stylebox_override("normal", UI.estilo(Color(0.08, 0.1, 0.2, 0.95), UI.DOURADO.lightened(0.35) if k == id else Color(0.3, 0.3, 0.42), 3 if k == id else 2, 10))
	lb_nome.text = str(c.get("nome", id))
	lb_sub.text = str(c.get("subtitulo", c.get("tags", "")))
	lb_desc.text = str(c.get("descricao", ""))
	for n in caixa_hab.get_children():
		n.queue_free()
	lb_hab_desc.text = "Toque numa habilidade para ver o que ela faz."
	for h in c.get("habilidades", []):
		var b := Button.new()
		b.custom_minimum_size = Vector2(120, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal", UI.estilo(Color(0.06, 0.07, 0.14), UI.DOURADO, 2, 10))
		b.add_theme_stylebox_override("hover", UI.estilo(Color(0.1, 0.12, 0.22), UI.DOURADO.lightened(0.3), 2, 10))
		b.add_theme_stylebox_override("pressed", UI.estilo(Color(0.1, 0.12, 0.22), Color.WHITE, 2, 10))
		var vb := VBoxContainer.new()
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(vb)
		var icone := ColorRect.new()
		icone.color = Dados.cor(h.get("cor", "#888888"))
		icone.custom_minimum_size = Vector2(40, 40)
		icone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(icone)
		var nm := UI.rotulo(str(h.get("nome", "")), 15)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(nm)
		var desc := "%s: %s (mana %d · recarga %ds)" % [h.get("nome", ""), h.get("descricao", ""), int(h.get("custo_mp", 0)), int(h.get("recarga", 0))]
		b.pressed.connect(func(): lb_hab_desc.text = desc)
		caixa_hab.add_child(b)
	var s: Dictionary = c.get("suprema", {})
	lb_sup_nome.text = "Suprema: " + str(s.get("nome", "-"))
	lb_sup_desc.text = str(s.get("descricao", ""))
	var at: Dictionary = c.get("atributos", {})
	for k in barras:
		var tw := create_tween()
		tw.tween_property(barras[k], "value", float(at.get(k, 50)), 0.3)

func _mostrar_skin(id: String) -> void:
	skin_id = id
	heroi.construir(Dados.skins.get(id, {}))
	heroi.atacar()
	if lb_skin:
		var total := skins_classe.size()
		lb_skin.text = "%s  (%d/%d)" % [str(Dados.skins.get(id, {}).get("nome", id)), skins_classe.find(id) + 1, total]

func _trocar_skin(passo: int) -> void:
	if skins_classe.size() < 2:
		return
	var i := (skins_classe.find(skin_id) + passo + skins_classe.size()) % skins_classe.size()
	_mostrar_skin(skins_classe[i])

func _jogar() -> void:
	Rede.classe_id = classe_id
	Rede.skin_id = skin_id
	Dados.trocar_cena("res://scenes/mundo.tscn", "Conectando..." if Rede.modo == "cliente" else "Entrando no mundo...")

# ---------- cenário 3D (biblioteca com pedestal e cristais) ----------

func _cenario() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#140d24")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8a78c8")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 38
	cam.position = Vector3(0, 1.7, 6.6)
	add_child(cam)
	cam.look_at(Vector3(0, 1.25, 0))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 25, 0)
	sol.light_energy = 0.9
	sol.light_color = Color("#ffe8d0")
	add_child(sol)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 0.4, 1.2)
	luz.light_color = Color("#ff70e0")
	luz.omni_range = 4.0
	luz.light_energy = 0.8
	add_child(luz)
	# chão
	_caixa(Vector3(0, -0.1, 0), Vector3(16, 0.2, 10), Color("#2a2034"))
	# pedestal
	_cilindro(Vector3(0, 0.15, 0), 1.6, 0.3, Color("#3a3446"))
	_cilindro(Vector3(0, 0.4, 0), 1.25, 0.2, Color("#4a4458"))
	_cilindro(Vector3(0, 0.56, 0), 1.0, 0.12, Color("#ff9af0"), true)
	# cristais
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for lado in [-1, 1]:
		for k in 3:
			var p := Vector3(lado * (1.7 + k * 0.45), 0, 0.4 - k * 0.5)
			var h := rng.randf_range(0.7, 1.6)
			var c := _caixa(p + Vector3(0, h * 0.5, 0), Vector3(0.25, h, 0.25), Color("#d07aff").lightened(k * 0.1), true)
			c.rotation.z = lado * rng.randf_range(0.05, 0.25)
	# estantes com livros
	var cores := [Color("#b83a3a"), Color("#3a6ab8"), Color("#3a8a4a"), Color("#c8a03a"), Color("#8a3ab0"), Color("#d8782a")]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 1, 1)
	mm.mesh = bm
	var livros := []
	for prat in 5:
		var y := 0.3 + prat * 1.1
		_caixa(Vector3(0, y - 0.08, -3.0), Vector3(14, 0.12, 0.7), Color("#4a2e1c"))
		var x := -6.8
		while x < 6.8:
			var lw := rng.randf_range(0.14, 0.26)
			var lh := rng.randf_range(0.55, 0.85)
			livros.append([Vector3(x + lw * 0.5, y + lh * 0.5, -3.0), Vector3(lw * 0.92, lh, 0.5), cores[rng.randi() % cores.size()].darkened(rng.randf_range(0, 0.3))])
			x += lw
	mm.instance_count = livros.size()
	for i in livros.size():
		var l = livros[i]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(l[1]), l[0]))
		mm.set_instance_color(i, l[2])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	mmi.material_override = m
	add_child(mmi)
	_caixa(Vector3(0, 3, -3.45), Vector3(14, 6.5, 0.2), Color("#2a1a12"))
	for x in [-2.2, 2.2]:
		_caixa(Vector3(x, 2.2, -2.5), Vector3(0.12, 0.4, 0.12), Color("#f0e0c0"))
		_caixa(Vector3(x, 2.45, -2.5), Vector3(0.08, 0.1, 0.08), Color("#ffb040"), true)
		var vela := OmniLight3D.new()
		vela.position = Vector3(x, 2.5, -2.3)
		vela.light_color = Color("#ffb050")
		vela.omni_range = 3.0
		add_child(vela)

func _caixa(p: Vector3, tam: Vector3, cor: Color, brilho := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = Dados.mat(cor, brilho)
	mi.position = p
	add_child(mi)
	return mi

func _cilindro(p: Vector3, r: float, h: float, cor: Color, brilho := false) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	mi.mesh = c
	mi.material_override = Dados.mat(cor, brilho)
	mi.position = p
	add_child(mi)

# ---------- interface ----------

func _interface() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = UI.tema()
	cl.add_child(raiz)

	var titulo := UI.rotulo("Escolha sua classe", 40, UI.DOURADO.lightened(0.2), 10)
	titulo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	titulo.offset_left = -300
	titulo.offset_right = 300
	titulo.offset_top = 12
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(titulo)
	var dica := UI.rotulo("Arraste o herói para girar", 17)
	dica.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	dica.offset_left = -300
	dica.offset_right = 300
	dica.offset_top = 62
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(dica)

	# skin (embaixo, no centro)
	var hs := HBoxContainer.new()
	hs.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hs.offset_left = -200
	hs.offset_right = 200
	hs.offset_top = -78
	hs.offset_bottom = -18
	hs.alignment = BoxContainer.ALIGNMENT_CENTER
	hs.add_theme_constant_override("separation", 10)
	raiz.add_child(hs)
	var be := UI.botao("<", Color("#3a3a6a"), Color.WHITE, 26)
	be.custom_minimum_size = Vector2(56, 52)
	be.pressed.connect(_trocar_skin.bind(-1))
	hs.add_child(be)
	var painel_skin := UI.painel()
	painel_skin.custom_minimum_size = Vector2(250, 0)
	hs.add_child(painel_skin)
	lb_skin = UI.rotulo("", 19, UI.DOURADO.lightened(0.3))
	lb_skin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	painel_skin.add_child(lb_skin)
	var bd := UI.botao(">", Color("#3a3a6a"), Color.WHITE, 26)
	bd.custom_minimum_size = Vector2(56, 52)
	bd.pressed.connect(_trocar_skin.bind(1))
	hs.add_child(bd)

	# esquerda: lista de classes
	var pe := PanelContainer.new()
	pe.add_theme_stylebox_override("panel", UI.estilo())
	pe.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	pe.offset_left = 12
	pe.offset_top = 12
	pe.offset_bottom = -12
	pe.offset_right = 372
	raiz.add_child(pe)
	var ve := VBoxContainer.new()
	ve.add_theme_constant_override("separation", 8)
	pe.add_child(ve)
	var tc := UI.rotulo("Classes", 30, UI.DOURADO.lightened(0.2), 8)
	tc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ve.add_child(tc)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ve.add_child(sc)
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	sc.add_child(lista)
	for id in Dados.ordem_classes:
		var c: Dictionary = Dados.classes[id]
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 72)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("hover", UI.estilo(Color(0.12, 0.14, 0.26, 0.95), UI.DOURADO, 2, 10))
		b.add_theme_stylebox_override("pressed", UI.estilo(Color(0.12, 0.14, 0.26, 0.95), Color.WHITE, 2, 10))
		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 10
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 12)
		b.add_child(hb)
		var ic := ColorRect.new()
		ic.color = Dados.cor(c.get("cor", "#888"))
		ic.custom_minimum_size = Vector2(46, 46)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ic)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(vb)
		vb.add_child(UI.rotulo(str(c.get("nome", id)), 22, Color.WHITE))
		vb.add_child(UI.rotulo(str(c.get("tags", "")), 15, Color(0.75, 0.78, 0.9)))
		b.pressed.connect(selecionar.bind(id))
		lista.add_child(b)
		cartoes[id] = b
	var voltar := UI.botao("Voltar", Color("#6a6a78"), Color.WHITE, 20)
	voltar.custom_minimum_size.y = 50
	voltar.pressed.connect(func(): Dados.trocar_cena("res://scenes/menu.tscn"))
	ve.add_child(voltar)

	# direita: detalhes
	var pd := PanelContainer.new()
	pd.add_theme_stylebox_override("panel", UI.estilo())
	pd.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	pd.offset_right = -12
	pd.offset_top = 12
	pd.offset_bottom = -12
	pd.offset_left = -440
	raiz.add_child(pd)
	var sd := ScrollContainer.new()
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pd.add_child(sd)
	var vd := VBoxContainer.new()
	vd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vd.add_theme_constant_override("separation", 8)
	sd.add_child(vd)
	lb_nome = UI.rotulo("", 32, UI.DOURADO.lightened(0.2), 8)
	lb_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vd.add_child(lb_nome)
	lb_sub = UI.rotulo("", 17, UI.ROXO)
	lb_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vd.add_child(lb_sub)
	lb_desc = UI.rotulo("", 18)
	lb_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vd.add_child(lb_desc)
	vd.add_child(_titulo_secao("Habilidades"))
	caixa_hab = HBoxContainer.new()
	caixa_hab.add_theme_constant_override("separation", 8)
	vd.add_child(caixa_hab)
	lb_hab_desc = UI.rotulo("", 15, Color(0.85, 0.88, 1.0))
	lb_hab_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vd.add_child(lb_hab_desc)
	var ps := PanelContainer.new()
	ps.add_theme_stylebox_override("panel", UI.estilo(Color(0.06, 0.05, 0.14), UI.ROXO, 2, 10))
	vd.add_child(ps)
	var vs := VBoxContainer.new()
	ps.add_child(vs)
	lb_sup_nome = UI.rotulo("", 19, UI.DOURADO.lightened(0.2))
	vs.add_child(lb_sup_nome)
	lb_sup_desc = UI.rotulo("", 15)
	lb_sup_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vs.add_child(lb_sup_desc)
	vd.add_child(_titulo_secao("Atributos"))
	for par in [["vida", "Vida", Color("#d83a3a")], ["dano", "Dano", Color("#e8962a")], ["velocidade", "Velocidade", Color("#3a8ae8")]]:
		var hb := HBoxContainer.new()
		vd.add_child(hb)
		var l := UI.rotulo(par[1], 18)
		l.custom_minimum_size.x = 120
		hb.add_child(l)
		var br := UI.barra(par[2], 20)
		br.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		br.max_value = 100
		br.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(br)
		barras[par[0]] = br
	var esp := Control.new()
	esp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vd.add_child(esp)
	var jogar := UI.botao("Jogar", Color(0.95, 0.64, 0.12), Color(0.2, 0.1, 0.0), 30)
	jogar.custom_minimum_size.y = 64
	jogar.pressed.connect(_jogar)
	vd.add_child(jogar)

func _titulo_secao(t: String) -> Label:
	var l := UI.rotulo("— " + t + " —", 22, UI.DOURADO.lightened(0.2))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
