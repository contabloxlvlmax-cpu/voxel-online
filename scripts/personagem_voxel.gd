class_name PersonagemVoxel
extends Node3D
## Personagem chibi feito de blocos, montado a partir de uma skin JSON (data/skins/).
## Para mudar a aparência de qualquer personagem você edita só o JSON.
## Se a skin tiver "modelo": "res://assets/modelos/x.glb" (exportado do Blockbench),
## o modelo é usado no lugar dos blocos.

const CAB := Vector3(0.8, 0.72, 0.72)
const TRONCO := Vector3(0.56, 0.5, 0.36)
const BRACO := Vector3(0.2, 0.46, 0.22)
const PERNA := Vector3(0.22, 0.3, 0.24)

var cabeca: Node3D
var corpo: Node3D
var braco_e: Node3D
var braco_d: Node3D
var perna_e: Node3D
var perna_d: Node3D
var velocidade_anim := 0.0
var ataque_t := 1.0
var caido := false
var usa_modelo := false
var _t := 0.0
var _paleta := {}
var _escala_base := Vector3.ONE
static var _tex_cache := {}

func construir(skin: Dictionary) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	cabeca = null
	perna_e = null
	usa_modelo = false
	scale = Vector3.ONE * float(skin.get("escala", 1.0))
	_escala_base = scale
	var modelo := str(skin.get("modelo", ""))
	if modelo != "" and ResourceLoader.exists(modelo):
		var cena: PackedScene = load(modelo)
		add_child(cena.instantiate())
		usa_modelo = true
		return
	_paleta = {}
	var pal: Dictionary = skin.get("paleta", {})
	for k in pal:
		_paleta[str(k)] = Dados.cor(pal[k])
	var cab: Dictionary = skin.get("cabeca", {})
	var tro: Dictionary = skin.get("corpo", {})
	var bra: Dictionary = skin.get("bracos", {})
	var per: Dictionary = skin.get("pernas", {})

	perna_e = _pivo(self, Vector3(-0.13, PERNA.y, 0))
	perna_d = _pivo(self, Vector3(0.13, PERNA.y, 0))
	for p in [perna_e, perna_d]:
		_bloco(p, Vector3(0, -PERNA.y * 0.5, 0), PERNA, _cor(per, "cor", "#5b3a22"))
		_bloco(p, Vector3(0, -PERNA.y + 0.06, 0.02), Vector3(PERNA.x + 0.03, 0.12, PERNA.z + 0.05), _cor(per, "botas", "#3a2515"))

	corpo = _pivo(self, Vector3(0, PERNA.y, 0))
	_bloco(corpo, Vector3(0, TRONCO.y * 0.5, 0), TRONCO, _cor(tro, "cor", "#2b4aa8"), {"frente": tro.get("frente"), "tras": tro.get("tras")})
	if tro.has("cinto"):
		_bloco(corpo, Vector3(0, 0.07, 0), Vector3(TRONCO.x + 0.03, 0.08, TRONCO.z + 0.03), _cor(tro, "cinto", "#3a2515"))

	var y_ombro := TRONCO.y - 0.05
	braco_e = _pivo(corpo, Vector3(-(TRONCO.x + BRACO.x) * 0.5, y_ombro, 0))
	braco_d = _pivo(corpo, Vector3((TRONCO.x + BRACO.x) * 0.5, y_ombro, 0))
	for b in [braco_e, braco_d]:
		_bloco(b, Vector3(0, -BRACO.y * 0.5 + 0.04, 0), BRACO, _cor(bra, "cor", "#2b4aa8"))
		_bloco(b, Vector3(0, -BRACO.y + 0.05, 0), Vector3(BRACO.x + 0.01, 0.12, BRACO.z + 0.01), _cor(bra, "maos", "#f2c28c"))
		if bra.has("ombreira"):
			_bloco(b, Vector3(0, 0.03, 0), Vector3(BRACO.x + 0.1, 0.14, BRACO.z + 0.1), _cor(bra, "ombreira", "#cfcfcf"))

	cabeca = _pivo(corpo, Vector3(0, TRONCO.y, 0))
	_bloco(cabeca, Vector3(0, CAB.y * 0.5, 0), CAB, _cor(cab, "cor", "#f2c28c"),
		{"frente": cab.get("frente"), "tras": cab.get("tras"), "lados": cab.get("lados"), "topo": cab.get("topo")})

	var partes := {"cabeca": cabeca, "corpo": corpo, "braco_e": braco_e, "braco_d": braco_d,
		"perna_e": perna_e, "perna_d": perna_d, "raiz": self}
	for a in skin.get("acessorios", []):
		var alvo: Node3D = partes.get(str(a.get("parte", "cabeca")), cabeca)
		var bl := _bloco(alvo, _v3(a.get("pos", [0, 0, 0])), _v3(a.get("tam", [0.1, 0.1, 0.1])),
			_cor(a, "cor", "#ffffff"), {"frente": a.get("frente")}, bool(a.get("brilho", false)))
		if a.has("rot"):
			bl.rotation_degrees = _v3(a["rot"])

	var arma: Dictionary = skin.get("arma", {})
	if not arma.is_empty():
		_montar_arma(_pivo(braco_d, Vector3(0, -BRACO.y + 0.05, 0.02)), arma)
		if bool(arma.get("duplo", false)):
			_montar_arma(_pivo(braco_e, Vector3(0, -BRACO.y + 0.05, 0.02)), arma)
	var escudo: Dictionary = skin.get("escudo", {})
	if not escudo.is_empty():
		var s := _bloco(braco_e, Vector3(-0.08, -0.24, 0.16), Vector3(0.42, 0.48, 0.06), _cor(escudo, "cor", "#2b4aa8"), {"frente": escudo.get("frente")})
		s.rotation_degrees.y = -25
		if escudo.has("borda"):
			_bloco(s, Vector3(0, 0, -0.012), Vector3(0.48, 0.54, 0.05), _cor(escudo, "borda", "#e0b040"))

func atacar() -> void:
	ataque_t = 0.0

## Pisca (branco por padrão) quando leva um golpe.
func piscar(cor := Color(1, 1, 1)) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(cor, 0.65)
	var malhas := find_children("*", "MeshInstance3D", true, false)
	for mi in malhas:
		mi.material_overlay = m
	scale = _escala_base * Vector3(1.12, 0.9, 1.12)
	get_tree().create_timer(0.09).timeout.connect(func():
		if not is_instance_valid(self):
			return
		scale = _escala_base
		for mi in malhas:
			if is_instance_valid(mi):
				mi.material_overlay = null)

## Sombra redonda no chão (ajuda muito a "assentar" o personagem no cenário).
static func sombra(raio: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(raio * 2.0, raio * 2.0)
	mi.mesh = q
	mi.rotation_degrees.x = -90
	mi.position.y = 0.04
	if not _tex_cache.has("sombra"):
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.5))
		g.set_color(1, Color(0, 0, 0, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		var m := StandardMaterial3D.new()
		m.albedo_texture = gt
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tex_cache["sombra"] = m
	mi.material_override = _tex_cache["sombra"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Retrato 2D (para o HUD) feito com o desenho do rosto da skin.
static func retrato(skin: Dictionary) -> ImageTexture:
	var pal := {}
	var p: Dictionary = skin.get("paleta", {})
	for k in p:
		pal[str(k)] = Dados.cor(p[k])
	var cab: Dictionary = skin.get("cabeca", {})
	var base_txt := str(cab.get("cor", "#f2c28c"))
	var base: Color = pal[base_txt] if pal.has(base_txt) else Dados.cor(base_txt)
	var linhas: Array = cab.get("frente", [])
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(base)
	for y in min(8, linhas.size()):
		var l := str(linhas[y])
		for x in min(8, l.length()):
			if pal.has(l[x]):
				img.set_pixel(x, y, pal[l[x]])
	img.resize(64, 64, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	if caido:
		rotation.x = lerp(rotation.x, -PI * 0.5, min(1.0, delta * 8.0))
		position.y = lerp(position.y, 0.35, min(1.0, delta * 8.0))
	elif rotation.x != 0.0:
		rotation.x = lerp(rotation.x, 0.0, min(1.0, delta * 8.0))
		position.y = lerp(position.y, 0.0, min(1.0, delta * 8.0))
	if usa_modelo or perna_e == null:
		return
	_t += delta
	var v := velocidade_anim
	var s := sin(_t * 11.0)
	perna_e.rotation.x = s * 0.7 * v
	perna_d.rotation.x = -s * 0.7 * v
	braco_e.rotation.x = -s * 0.6 * v
	corpo.position.y = PERNA.y + absf(sin(_t * 11.0)) * 0.05 * v + sin(_t * 2.2) * 0.012
	if ataque_t < 1.0:
		ataque_t = min(1.0, ataque_t + delta / 0.3)
		var a := ataque_t
		var r: float
		if a < 0.35:
			r = lerp(0.0, -2.6, a / 0.35)
		elif a < 0.6:
			r = lerp(-2.6, -0.2, (a - 0.35) / 0.25)
		else:
			r = lerp(-0.2, 0.0, (a - 0.6) / 0.4)
		braco_d.rotation.x = r
		corpo.rotation.y = sin(a * PI) * 0.25
	else:
		braco_d.rotation.x = s * 0.6 * v
		corpo.rotation.y = 0.0

# ---------- montagem ----------

func _montar_arma(mao: Node3D, a: Dictionary) -> void:
	var tipo := str(a.get("tipo", "espada"))
	var cor := _cor(a, "cor", "#dfe3ea")
	var cabo := _cor(a, "cabo", "#6b4a2a")
	var det := _cor(a, "detalhe", "#e0b040")
	var g := Node3D.new()
	mao.add_child(g)
	g.rotation_degrees = Vector3(70, 0, 0)
	match tipo:
		"espada":
			_bloco(g, Vector3(0, 0, 0), Vector3(0.07, 0.22, 0.07), cabo)
			_bloco(g, Vector3(0, 0.13, 0), Vector3(0.26, 0.05, 0.09), det)
			_bloco(g, Vector3(0, 0.5, 0), Vector3(0.1, 0.68, 0.04), cor)
		"machado":
			_bloco(g, Vector3(0, 0.25, 0), Vector3(0.07, 0.8, 0.07), cabo)
			_bloco(g, Vector3(0.13, 0.55, 0), Vector3(0.22, 0.3, 0.04), cor)
			_bloco(g, Vector3(-0.13, 0.55, 0), Vector3(0.22, 0.3, 0.04), cor)
		"cajado":
			g.rotation_degrees = Vector3(12, 0, 0)
			_bloco(g, Vector3(0, 0.25, 0), Vector3(0.07, 1.15, 0.07), cabo)
			_bloco(g, Vector3(0, 0.9, 0), Vector3(0.18, 0.18, 0.18), cor, {}, true)
		"maca":
			_bloco(g, Vector3(0, 0.15, 0), Vector3(0.07, 0.5, 0.07), cabo)
			_bloco(g, Vector3(0, 0.45, 0), Vector3(0.2, 0.2, 0.2), cor)
		"adaga":
			_bloco(g, Vector3(0, 0, 0), Vector3(0.06, 0.14, 0.06), cabo)
			_bloco(g, Vector3(0, 0.2, 0), Vector3(0.07, 0.3, 0.03), cor)
		"arco":
			g.rotation_degrees = Vector3.ZERO
			_bloco(g, Vector3(0, 0, 0), Vector3(0.07, 0.24, 0.07), cabo)
			var sup := _bloco(g, Vector3(0, 0.28, 0.05), Vector3(0.05, 0.36, 0.05), cor)
			sup.rotation_degrees.x = 25
			var inf := _bloco(g, Vector3(0, -0.28, 0.05), Vector3(0.05, 0.36, 0.05), cor)
			inf.rotation_degrees.x = -25
			_bloco(g, Vector3(0, 0, 0.13), Vector3(0.015, 0.92, 0.015), _cor(a, "corda", "#f0f0f0"))

func _pivo(pai: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	pai.add_child(n)
	return n

func _bloco(pai: Node3D, pos: Vector3, tam: Vector3, cor: Color, faces: Dictionary = {}, brilho := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = Dados.mat(cor, brilho)
	mi.position = pos
	pai.add_child(mi)
	for lado in faces:
		var padrao = faces[lado]
		if not (padrao is Array) or padrao.is_empty():
			continue
		match lado:
			"frente":
				_face(mi, padrao, Vector2(tam.x, tam.y), Vector3(0, 0, tam.z * 0.5 + 0.004), Vector3.ZERO)
			"tras":
				_face(mi, padrao, Vector2(tam.x, tam.y), Vector3(0, 0, -tam.z * 0.5 - 0.004), Vector3(0, 180, 0))
			"lados":
				_face(mi, padrao, Vector2(tam.z, tam.y), Vector3(tam.x * 0.5 + 0.004, 0, 0), Vector3(0, 90, 0))
				_face(mi, padrao, Vector2(tam.z, tam.y), Vector3(-tam.x * 0.5 - 0.004, 0, 0), Vector3(0, -90, 0))
			"topo":
				_face(mi, padrao, Vector2(tam.x, tam.z), Vector3(0, tam.y * 0.5 + 0.004, 0), Vector3(-90, 0, 0))
	return mi

## Desenha um "pixel art" (lista de linhas de texto) numa face do bloco.
func _face(pai: Node3D, padrao: Array, tam: Vector2, pos: Vector3, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	mi.material_override = _material_textura(padrao)
	mi.position = pos
	mi.rotation_degrees = rot
	pai.add_child(mi)

func _material_textura(padrao: Array) -> StandardMaterial3D:
	var chave := str(padrao) + str(_paleta)
	if _tex_cache.has(chave):
		return _tex_cache[chave]
	var h := padrao.size()
	var w := 1
	for l in padrao:
		w = max(w, str(l).length())
	var img := Image.create(w, max(h, 1), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var linha := str(padrao[y])
		for x in linha.length():
			var ch := linha[x]
			if _paleta.has(ch):
				img.set_pixel(x, y, _paleta[ch])
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 1.0
	_tex_cache[chave] = m
	return m

## Aceita "#rrggbb" ou uma letra da paleta.
func _cor(d: Dictionary, chave: String, padrao: String) -> Color:
	var v := str(d.get(chave, padrao))
	if _paleta.has(v):
		return _paleta[v]
	return Dados.cor(v, Dados.cor(padrao))

func _v3(a) -> Vector3:
	if a is Array and a.size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO
