class_name Construtor
extends RefCounted
## Junta milhares de blocos do cenário em pouquíssimas malhas (uma normal e uma que brilha).
## Isso deixa o celular desenhar o mapa inteiro de uma vez, mesmo com muito detalhe.
## Uso: var c := Construtor.new(); c.caixa(...); c.cone(...); c.finalizar(no_pai)

## O cenário é dividido em blocos (TAM_BLOCO x TAM_BLOCO metros): cada bloco vira uma malha.
## Assim cada pedaço recebe as luzes perto dele (o celular aceita poucas luzes por objeto).
const TAM_BLOCO := 8.0

var _blocos := {}
var _atual: Array = []

func _escolher(pos: Vector3, brilho: bool) -> void:
	var chave := Vector3i(int(floor(pos.x / TAM_BLOCO)), 0, int(floor(pos.z / TAM_BLOCO)))
	var k := [chave, brilho]
	var id := str(k)
	if not _blocos.has(id):
		_blocos[id] = [[], [], [], brilho]
	_atual = _blocos[id]

func _tri(a: Vector3, b: Vector3, c: Vector3, cor: Color, _brilho: bool) -> void:
	var n := (c - a).cross(b - a).normalized()
	var v: Array = _atual[0]
	var nn: Array = _atual[1]
	var cc: Array = _atual[2]
	v.append(a); v.append(b); v.append(c)
	nn.append(n); nn.append(n); nn.append(n)
	cc.append(cor); cc.append(cor); cc.append(cor)

## Quadrilátero com os cantos em sentido anti-horário vistos de fora.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color, brilho: bool) -> void:
	_tri(a, c, b, cor, brilho)
	_tri(a, d, c, cor, brilho)

## Bloco com centro c e tamanho t. "base" gira o bloco. As faces de cima são um pouco mais claras.
func caixa(c: Vector3, t: Vector3, cor: Color, base := Basis(), brilho := false) -> void:
	_escolher(c, brilho)
	var h := t * 0.5
	var p := []
	for k in 8:
		var l := Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z)
		p.append(c + base * l)
	var topo := cor if brilho else cor.lightened(0.08)
	var lado := cor if brilho else cor.darkened(0.06)
	_quad(p[2], p[6], p[7], p[3], topo, brilho)        # cima
	_quad(p[0], p[1], p[5], p[4], cor.darkened(0.3), brilho)  # baixo
	_quad(p[4], p[5], p[7], p[6], cor, brilho)         # frente (+z)
	_quad(p[1], p[0], p[2], p[3], cor, brilho)         # trás (-z)
	_quad(p[5], p[1], p[3], p[7], lado, brilho)        # direita (+x)
	_quad(p[0], p[4], p[6], p[2], lado, brilho)        # esquerda (-x)

## Telhado de duas águas: cumeeira ao longo de X.
func telhado(c: Vector3, t: Vector3, cor: Color, base := Basis()) -> void:
	_escolher(c, false)
	var h := t * 0.5
	var a := c + base * Vector3(-h.x, -h.y, -h.z)
	var b := c + base * Vector3(h.x, -h.y, -h.z)
	var d := c + base * Vector3(-h.x, -h.y, h.z)
	var e := c + base * Vector3(h.x, -h.y, h.z)
	var ta := c + base * Vector3(-h.x, h.y, 0)
	var tb := c + base * Vector3(h.x, h.y, 0)
	_quad(d, e, tb, ta, cor, false)
	_quad(b, a, ta, tb, cor.darkened(0.12), false)
	_tri(a, d, ta, cor.darkened(0.2), false)
	_tri(e, b, tb, cor.darkened(0.2), false)

## Cone/pirâmide de poucos lados (pinheiros low-poly, telhados de torre).
func cone(base_c: Vector3, raio: float, altura: float, lados: int, cor: Color, giro := 0.0) -> void:
	_escolher(base_c, false)
	var topo := base_c + Vector3(0, altura, 0)
	for i in lados:
		var a0 := giro + TAU * i / lados
		var a1 := giro + TAU * (i + 1) / lados
		var p0 := base_c + Vector3(cos(a0), 0, sin(a0)) * raio
		var p1 := base_c + Vector3(cos(a1), 0, sin(a1)) * raio
		_tri(p1, p0, topo, cor.lightened(0.05 * (i % 2)), false)
		_tri(p0, p1, base_c, cor.darkened(0.3), false)

## Disco/cilindro de poucos lados.
func cilindro(base_c: Vector3, raio: float, altura: float, lados: int, cor: Color, brilho := false) -> void:
	_escolher(base_c, brilho)
	var topo := base_c + Vector3(0, altura, 0)
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		var d0 := Vector3(cos(a0), 0, sin(a0)) * raio
		var d1 := Vector3(cos(a1), 0, sin(a1)) * raio
		_quad(base_c + d1, base_c + d0, topo + d0, topo + d1, cor.darkened(0.05), brilho)
		_tri(topo + d0, topo, topo + d1, cor.lightened(0.06), brilho)

func finalizar(pai: Node3D) -> void:
	for id in _blocos:
		var b: Array = _blocos[id]
		if b[0].size() > 0:
			pai.add_child(_malha(PackedVector3Array(b[0]), PackedVector3Array(b[1]), PackedColorArray(b[2]), b[3]))

func _malha(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, brilho: bool) -> MeshInstance3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	if brilho:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.name = "CenarioBrilho" if brilho else "Cenario"
	return mi
