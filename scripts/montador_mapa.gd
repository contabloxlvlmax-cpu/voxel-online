class_name MontadorMapa
extends RefCounted
## Monta o cenário a partir do mapa desenhado com letras (data/mapas/*.json).
## Quase tudo vai para uma malha só (Construtor), o que deixa o jogo leve no celular.
## Para criar um elemento novo: adicione uma letra no "match" de montar() e uma função que desenhe.

const LUZES_VARAL := [Color("#ff4a5a"), Color("#4aff7a"), Color("#ffd84a"), Color("#4aa8ff"), Color("#ff7ae0"), Color("#ffffff")]
const PEDRA := ["#", "H", "F", "L", "N", "P", "X", "M", "O"]

var mundo: Node3D
var mapa: Dictionary
var c := Construtor.new()
var rng := RandomNumberGenerator.new()
var linhas: Array = []
var largura := 0
var altura := 0
var origem := Vector3.ZERO
var spawn_jogador := Vector3.ZERO
var spawns_monstros: Array = []
var npcs: Array = []
var postes: Array = []
var feixes: Array = []
var noite := true

func montar(m: Node3D, dados_mapa: Dictionary) -> void:
	mundo = m
	mapa = dados_mapa
	noite = str(mapa.get("ambiente", "noite")) == "noite"
	rng.seed = 4321
	linhas = mapa.get("linhas", [])
	altura = linhas.size()
	for l in linhas:
		largura = max(largura, str(l).length())
	origem = Vector3(-largura * 0.5, 0, -altura * 0.5)
	var monstros_leg: Dictionary = mapa.get("monstros", {})
	for z in altura:
		for x in largura:
			var ch := letra(x, z)
			var p := origem + Vector3(x + 0.5, 0, z + 0.5)
			_chao(ch, p, x, z)
			match ch:
				"T": _arvore(p)
				"W": _muro(p, x, z)
				"H": _casa(p)
				"F": _fonte(p)
				"L": _poste(p)
				"~": _solido(p + Vector3(0, 0.5, 0), Vector3(1, 1, 1))
				"R": _rocha(p)
				"C": _cristal(p)
				"X": _arvore_natal(p)
				"M": _barraca(p)
				"O": _tocha(p)
				"P": spawn_jogador = p
				"N": npcs.append(p)
				_:
					if monstros_leg.has(ch):
						spawns_monstros.append({"tipo": monstros_leg[ch], "pos": p})
	_varais()
	_agua()
	c.finalizar(mundo)
	_limites()

func letra(x: int, z: int) -> String:
	if z < 0 or z >= altura or x < 0:
		return "."
	var l := str(linhas[z])
	return l[x] if x < l.length() else "."

func eh_pedra(ch: String) -> bool:
	return ch in PEDRA

## Cor de cada letra no minimapa.
func cor_minimapa(ch: String) -> Color:
	match ch:
		"#", "F", "L", "N", "P", "X", "M", "O": return Color("#5a6378")
		"H": return Color("#a8453a")
		"W": return Color("#2a2f3c")
		"=": return Color("#7a6040")
		"~": return Color("#2f6ab8")
		"T": return Color("#1f4a24")
		"R": return Color("#6a6f7a")
		"C": return Color("#a060e0")
	return Color("#3a6a32")

func imagem_minimapa() -> Image:
	var img := Image.create(largura, altura, false, Image.FORMAT_RGBA8)
	for z in altura:
		for x in largura:
			img.set_pixel(x, z, cor_minimapa(letra(x, z)))
	return img

## A vila (piso de pedra) é zona segura; o resto é perigo.
func zona_segura(pos: Vector3) -> bool:
	var x := int(floor(pos.x - origem.x))
	var z := int(floor(pos.z - origem.z))
	return eh_pedra(letra(x, z))

# ---------------- chão ----------------

func _chao(ch: String, p: Vector3, x: int, z: int) -> void:
	var j := rng.randf_range(-0.035, 0.035)
	if eh_pedra(ch):
		c.caixa(p + Vector3(0, -0.2, 0), Vector3(1, 0.4, 1), Color("#232838"))
		var base := Color("#4c5468") if noite else Color("#8a909e")
		for k in 4:
			var o := Vector3(-0.25 + 0.5 * (k % 2), 0, -0.25 + 0.5 * (k / 2))
			var h := rng.randf_range(0.0, 0.025)
			c.caixa(p + o + Vector3(0, -0.04 + h * 0.5, 0), Vector3(0.45, 0.1 + h, 0.45), base.lightened(rng.randf_range(-0.08, 0.1)))
	elif ch == "=":
		c.caixa(p + Vector3(0, -0.2, 0), Vector3(1, 0.4, 1), Color("#5e4830").lightened(j))
		if rng.randf() < 0.3:
			c.caixa(p + Vector3(rng.randf_range(-0.35, 0.35), 0.02, rng.randf_range(-0.35, 0.35)), Vector3(0.12, 0.06, 0.1), Color("#6a6f7a"))
	elif ch == "~":
		c.caixa(p + Vector3(0, -0.45, 0), Vector3(1, 0.3, 1), Color("#1a2a40"))
	else:
		var verde := (Color("#2c5a2a") if noite else Color("#4f8a3a")).lightened(j * 1.5)
		c.caixa(p + Vector3(0, -0.2, 0), Vector3(1, 0.4, 1), verde)
		for k in rng.randi_range(1, 3):
			var o := Vector3(rng.randf_range(-0.4, 0.4), 0.06, rng.randf_range(-0.4, 0.4))
			c.caixa(p + o, Vector3(0.05, 0.14 + rng.randf() * 0.08, 0.05), verde.lightened(0.15))
		if ch == ",":
			var cores := [Color("#e04a5a"), Color("#f0d040"), Color("#7aa0ff"), Color("#f0f0f0"), Color("#ff9ad0")]
			for k in 3:
				var o := Vector3(rng.randf_range(-0.38, 0.38), 0.07, rng.randf_range(-0.38, 0.38))
				c.caixa(p + o, Vector3(0.11, 0.11, 0.11), cores[rng.randi() % cores.size()])

func _agua() -> void:
	# Superfície da água (malha própria, brilhante e meio transparente)
	var pontos := []
	for z in altura:
		for x in largura:
			if letra(x, z) == "~":
				pontos.append(origem + Vector3(x + 0.5, -0.12, z + 0.5))
	if pontos.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 0.06, 1)
	mm.mesh = bm
	mm.instance_count = pontos.size()
	for i in pontos.size():
		mm.set_instance_transform(i, Transform3D(Basis(), pontos[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.55, 1.0, 0.75)
	m.emission_enabled = true
	m.emission = Color(0.1, 0.35, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mundo.add_child(mi)

# ---------------- elementos ----------------

func _arvore(p: Vector3) -> void:
	p += Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
	var e := rng.randf_range(0.85, 1.3)
	var verde := (Color("#1f4a26") if noite else Color("#2f6a34")).lightened(rng.randf_range(-0.08, 0.1))
	c.caixa(p + Vector3(0, 0.4 * e, 0), Vector3(0.28, 0.8, 0.28) * e, Color("#4a3020"))
	if rng.randf() < 0.65:
		var giro := rng.randf() * TAU
		for k in 3:
			c.cone(p + Vector3(0, (0.6 + k * 0.65) * e, 0), (1.0 - k * 0.25) * e, 1.0 * e, 6, verde.lightened(k * 0.05), giro + k)
	else:
		c.caixa(p + Vector3(0, 1.45 * e, 0), Vector3(1.3, 1.0, 1.3) * e, verde)
		c.caixa(p + Vector3(0.3, 2.05, 0.15) * e, Vector3(0.8, 0.5, 0.8) * e, verde.lightened(0.07))
		c.caixa(p + Vector3(-0.35, 1.2, -0.3) * e, Vector3(0.7, 0.6, 0.7) * e, verde.darkened(0.08))
	_solido(p + Vector3(0, 1, 0), Vector3(0.5, 2, 0.5))

func _muro(p: Vector3, x: int, z: int) -> void:
	var pedra := Color("#3a4154") if noite else Color("#6a7080")
	c.caixa(p + Vector3(0, 0.9, 0), Vector3(1, 1.8, 1), pedra.lightened(rng.randf_range(-0.05, 0.05)))
	# faixas de pedra para dar textura
	for k in 3:
		c.caixa(p + Vector3(0, 0.35 + k * 0.5, 0), Vector3(1.02, 0.06, 1.02), pedra.darkened(0.25))
	# ameias (alternadas, como num castelo)
	if (x + z) % 2 == 0:
		c.caixa(p + Vector3(0, 2.0, 0), Vector3(0.9, 0.4, 0.9), pedra.lightened(0.05))
	else:
		c.caixa(p + Vector3(0, 1.85, 0), Vector3(1, 0.1, 1), pedra.darkened(0.1))
	_solido(p + Vector3(0, 1, 0), Vector3(1, 2, 1))

func _casa(p: Vector3) -> void:
	var dois_andares := rng.randf() < 0.45
	var alt := 2.6 if dois_andares else 1.8
	var parede := (Color("#b8ae96") if noite else Color("#e6dcc2")).lightened(rng.randf_range(-0.05, 0.05))
	var madeira := Color("#3a2418")
	var tetos := [Color("#8a2f2a"), Color("#2f4f8a"), Color("#3f6a3a"), Color("#6a3a8a"), Color("#8a5a2a")]
	var teto: Color = tetos[rng.randi() % tetos.size()]
	var gira := Basis(Vector3.UP, PI * 0.5) if rng.randf() < 0.5 else Basis()
	# base de pedra
	c.caixa(p + Vector3(0, 0.15, 0), Vector3(3.0, 0.3, 3.0), Color("#4a4a52"))
	c.caixa(p + Vector3(0, 0.3 + alt * 0.5, 0), Vector3(2.8, alt, 2.8), parede)
	# estrutura de madeira (enxaimel)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			c.caixa(p + Vector3(sx * 1.38, 0.3 + alt * 0.5, sz * 1.38), Vector3(0.16, alt, 0.16), madeira)
	c.caixa(p + Vector3(0, 0.3 + alt, 0), Vector3(2.92, 0.14, 2.92), madeira)
	if dois_andares:
		c.caixa(p + Vector3(0, 1.55, 0), Vector3(2.88, 0.12, 2.88), madeira)
	for lado in [-1, 1]:
		c.caixa(p + Vector3(lado * 0.7, 0.3 + alt * 0.5, 1.41), Vector3(0.1, alt, 0.04), madeira)
		c.caixa(p + Vector3(1.41, 0.3 + alt * 0.5, lado * 0.7), Vector3(0.04, alt, 0.1), madeira)
	# telhado com beiral
	var topo := 0.3 + alt
	c.telhado(p + Vector3(0, topo + 0.7, 0), Vector3(3.5, 1.4, 3.6), teto, gira)
	c.caixa(p + gira * Vector3(0.8, topo + 1.1, -0.6), Vector3(0.35, 1.0, 0.35), Color("#4a4e5a"))
	# porta e janelas acesas
	var luz := Color("#ffcf6a")
	c.caixa(p + Vector3(0, 0.85, 1.42), Vector3(0.6, 1.1, 0.06), Color("#4a2c1a"))
	c.caixa(p + Vector3(0, 1.42, 1.44), Vector3(0.7, 0.08, 0.06), madeira)
	var andares := [1.15] if not dois_andares else [1.0, 2.15]
	for y in andares:
		for sx in [-0.95, 0.95]:
			_janela(p + Vector3(sx, y, 1.42), Basis(), luz)
		for sz in [-0.6, 0.6]:
			_janela(p + Vector3(1.42, y, sz), Basis(Vector3.UP, PI * 0.5), luz)
			_janela(p + Vector3(-1.42, y, sz), Basis(Vector3.UP, PI * 0.5), luz)
	_solido(p + Vector3(0, 1.2, 0), Vector3(3, 2.4, 3))

func _janela(pos: Vector3, b: Basis, luz: Color) -> void:
	c.caixa(pos, Vector3(0.44, 0.44, 0.05), luz, b, true)
	c.caixa(pos + b * Vector3(0, 0, 0.02), Vector3(0.05, 0.44, 0.04), Color("#3a2418"), b)
	c.caixa(pos + b * Vector3(0, 0, 0.02), Vector3(0.44, 0.05, 0.04), Color("#3a2418"), b)

func _fonte(p: Vector3) -> void:
	var pedra := Color("#6a7288")
	c.cilindro(p, 1.6, 0.25, 8, Color("#3a4054"))
	c.cilindro(p + Vector3(0, 0.25, 0), 1.45, 0.35, 8, pedra)
	c.cilindro(p + Vector3(0, 0.5, 0), 1.2, 0.06, 8, Color("#3ab0ff"), true)
	c.caixa(p + Vector3(0, 1.0, 0), Vector3(0.36, 1.0, 0.36), pedra.lightened(0.1))
	c.cilindro(p + Vector3(0, 1.45, 0), 0.6, 0.15, 8, pedra.lightened(0.1))
	c.cilindro(p + Vector3(0, 1.6, 0), 0.5, 0.04, 8, Color("#7ae0ff"), true)
	feixes.append(p)
	_luz(p + Vector3(0, 1.9, 0), Color("#6ad0ff"), 7.0, 1.6)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 1.6
	cil.height = 1.2
	cs.shape = cil
	sb.add_child(cs)
	mundo.add_child(sb)
	sb.global_position = p + Vector3(0, 0.6, 0)

func _poste(p: Vector3) -> void:
	var ferro := Color("#1e2028")
	c.caixa(p + Vector3(0, 0.1, 0), Vector3(0.3, 0.2, 0.3), ferro)
	c.caixa(p + Vector3(0, 1.2, 0), Vector3(0.1, 2.2, 0.1), ferro)
	c.caixa(p + Vector3(0, 2.35, 0), Vector3(0.3, 0.35, 0.3), Color("#ffd27a"), Basis(), true)
	c.caixa(p + Vector3(0, 2.57, 0), Vector3(0.42, 0.08, 0.42), ferro)
	c.cone(p + Vector3(0, 2.6, 0), 0.22, 0.2, 4, ferro, PI * 0.25)
	_luz(p + Vector3(0, 2.3, 0), Color("#ffc870"), 6.5, 1.5)
	postes.append(p + Vector3(0, 2.5, 0))
	_solido(p + Vector3(0, 1, 0), Vector3(0.3, 2, 0.3))

func _tocha(p: Vector3) -> void:
	c.caixa(p + Vector3(0, 0.6, 0), Vector3(0.12, 1.2, 0.12), Color("#4a3020"))
	c.caixa(p + Vector3(0, 1.25, 0), Vector3(0.22, 0.12, 0.22), Color("#2a2a2a"))
	c.caixa(p + Vector3(0, 1.42, 0), Vector3(0.18, 0.26, 0.18), Color("#ff9a2a"), Basis(), true)
	c.caixa(p + Vector3(0, 1.58, 0), Vector3(0.1, 0.14, 0.1), Color("#ffe07a"), Basis(), true)
	_luz(p + Vector3(0, 1.5, 0), Color("#ff8a3a"), 5.0, 1.6)
	_solido(p + Vector3(0, 0.6, 0), Vector3(0.25, 1.2, 0.25))

func _arvore_natal(p: Vector3) -> void:
	var verde := Color("#1e5a2c")
	c.caixa(p + Vector3(0, 0.25, 0), Vector3(0.3, 0.5, 0.3), Color("#4a3020"))
	for k in 4:
		c.cone(p + Vector3(0, 0.45 + k * 0.75, 0), 1.3 - k * 0.28, 1.2, 8, verde.lightened(k * 0.04), k * 0.4)
	# bolinhas coloridas
	for i in 34:
		var hh := rng.randf_range(0.6, 3.3)
		var r := (1.25 - (hh - 0.45) / 3.6 * 1.1) * 0.85
		var a := rng.randf() * TAU
		c.caixa(p + Vector3(cos(a) * r, hh, sin(a) * r), Vector3(0.13, 0.13, 0.13), LUZES_VARAL[i % LUZES_VARAL.size()], Basis(), true)
	# estrela
	c.caixa(p + Vector3(0, 3.95, 0), Vector3(0.36, 0.36, 0.08), Color("#ffe04a"), Basis(Vector3.BACK, PI * 0.25), true)
	c.caixa(p + Vector3(0, 3.95, 0), Vector3(0.36, 0.36, 0.08), Color("#ffe04a"), Basis(), true)
	# presentes
	var cores := [Color("#c83a3a"), Color("#3a6ac8"), Color("#3aa85a"), Color("#c8a03a")]
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var t: float = rng.randf_range(0.28, 0.42)
		var pos := p + Vector3(cos(a) * 1.25, t * 0.5, sin(a) * 1.25)
		c.caixa(pos, Vector3(t, t, t), cores[i % 4])
		c.caixa(pos, Vector3(t + 0.02, t + 0.02, 0.07), Color("#f0e0a0"))
	_luz(p + Vector3(0, 2.5, 0), Color("#ffd8a0"), 6.0, 1.3)
	_solido(p + Vector3(0, 1.5, 0), Vector3(1.6, 3, 1.6))

func _barraca(p: Vector3) -> void:
	var listras := [[Color("#c83a3a"), Color("#f0f0e6")], [Color("#3a5ac8"), Color("#f0f0e6")], [Color("#3a9a4a"), Color("#f0f0e6")]]
	var par: Array = listras[rng.randi() % listras.size()]
	var madeira := Color("#5a3a22")
	for sx in [-0.85, 0.85]:
		for sz in [-0.5, 0.5]:
			c.caixa(p + Vector3(sx, 0.9, sz), Vector3(0.1, 1.8, 0.1), madeira)
	c.caixa(p + Vector3(0, 0.75, 0.15), Vector3(1.9, 0.1, 0.8), madeira.lightened(0.1))
	c.caixa(p + Vector3(0, 0.4, 0.15), Vector3(1.8, 0.7, 0.7), madeira.darkened(0.1))
	# mercadorias
	var cores := [Color("#e04a3a"), Color("#f0c040"), Color("#7ad04a"), Color("#a06ae0")]
	for i in 5:
		c.caixa(p + Vector3(-0.7 + i * 0.35, 0.88, 0.2 + rng.randf_range(-0.1, 0.1)), Vector3(0.2, 0.16, 0.2), cores[rng.randi() % cores.size()])
	# toldo listrado inclinado
	var inclina := Basis(Vector3.RIGHT, -0.35)
	for i in 8:
		var x := -0.98 + i * 0.28
		c.caixa(p + Vector3(x, 1.95, 0.05), Vector3(0.28, 0.06, 1.4), par[i % 2], inclina)
	for i in 8:
		c.caixa(p + Vector3(-0.98 + i * 0.28, 1.66, 0.72), Vector3(0.28, 0.2, 0.04), par[i % 2])
	_solido(p + Vector3(0, 0.9, 0.1), Vector3(1.9, 1.8, 1.0))

func _rocha(p: Vector3) -> void:
	var cinza := Color("#5a5f6a")
	c.caixa(p + Vector3(0, 0.35, 0), Vector3(0.9, 0.7, 0.8), cinza, Basis(Vector3.UP, rng.randf() * TAU))
	c.caixa(p + Vector3(0.2, 0.8, 0.1), Vector3(0.5, 0.4, 0.5), cinza.lightened(0.08), Basis(Vector3.UP, rng.randf() * TAU))
	_solido(p + Vector3(0, 0.5, 0), Vector3(0.9, 1, 0.9))

func _cristal(p: Vector3) -> void:
	var cor := Color("#c070ff")
	c.caixa(p + Vector3(0, 0.6, 0), Vector3(0.35, 1.2, 0.35), cor, Basis(Vector3.BACK, 0.15), true)
	c.caixa(p + Vector3(0.3, 0.35, 0.1), Vector3(0.25, 0.7, 0.25), cor.lightened(0.2), Basis(Vector3.BACK, -0.35), true)
	c.caixa(p + Vector3(-0.25, 0.3, -0.15), Vector3(0.2, 0.6, 0.2), cor.darkened(0.1), Basis(Vector3.RIGHT, 0.3), true)
	_luz(p + Vector3(0, 0.8, 0), cor, 3.5, 1.0)
	_solido(p + Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.7))

## Varais de luzinhas coloridas ligando os postes (como na referência).
func _varais() -> void:
	var feitos := {}
	for i in postes.size():
		var dists := []
		for j in postes.size():
			if i != j:
				dists.append([postes[i].distance_to(postes[j]), j])
		dists.sort_custom(func(a, b): return a[0] < b[0])
		for k in min(2, dists.size()):
			var d: float = dists[k][0]
			var j: int = dists[k][1]
			var chave := "%d-%d" % [min(i, j), max(i, j)]
			if d > 11.0 or feitos.has(chave):
				continue
			feitos[chave] = true
			_varal(postes[i], postes[j])

func _varal(a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 0.4)
	var dir := b - a
	var gira := Basis(Vector3.UP, atan2(dir.x, dir.z))
	for k in n + 1:
		var t: float = float(k) / max(n, 1)
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.7, 0)
		c.caixa(p, Vector3(0.02, 0.02, 0.4), Color("#202020"), gira)
		if k % 1 == 0:
			c.caixa(p - Vector3(0, 0.06, 0), Vector3(0.09, 0.11, 0.09), LUZES_VARAL[k % LUZES_VARAL.size()], Basis(), true)

# ---------------- ambiente (usado pelo jogo e pelo menu) ----------------

static func ambiente(pai: Node3D, tipo: String) -> void:
	var noite := tipo == "noite"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b1126") if noite else Color("#87b5e8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#5262a8") if noite else Color("#ffffff")
	env.ambient_light_energy = 0.62 if noite else 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.glow_enabled = not Dados.leve
	env.glow_intensity = 0.9
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color("#14204a") if noite else Color("#c8d8f0")
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	pai.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 150, 0)
	sol.light_color = Color("#9fb2ff") if noite else Color("#fff1dc")
	sol.light_energy = 0.55 if noite else 1.2
	sol.shadow_enabled = not Dados.leve
	sol.directional_shadow_max_distance = 40.0
	pai.add_child(sol)

## Feixe de luz (como na referência): marca a fonte da vila.
static func feixe(pai: Node3D, p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.25
	c.bottom_radius = 0.55
	c.height = 10.0
	c.radial_segments = 12
	c.cap_top = false
	c.cap_bottom = false
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.3, 0.85, 1.0, 0.22)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	mi.global_position = p + Vector3(0, 6.6, 0)

# ---------------- auxiliares ----------------

func _luz(p: Vector3, cor: Color, alcance: float, energia: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.omni_range = alcance
	l.light_energy = energia if noite else energia * 0.5
	l.omni_attenuation = 1.4
	mundo.add_child(l)
	l.global_position = p

func _solido(pos: Vector3, tam: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = tam
	cs.shape = bs
	sb.add_child(cs)
	mundo.add_child(sb)
	sb.global_position = pos

func _limites() -> void:
	var chao := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	chao.add_child(cs)
	mundo.add_child(chao)
	var w := float(largura)
	var h := float(altura)
	_solido(Vector3(0, 1, origem.z - 0.5), Vector3(w + 2, 2, 1))
	_solido(Vector3(0, 1, -origem.z + 0.5), Vector3(w + 2, 2, 1))
	_solido(Vector3(origem.x - 0.5, 1, 0), Vector3(1, 2, h + 2))
	_solido(Vector3(-origem.x + 0.5, 1, 0), Vector3(1, 2, h + 2))
