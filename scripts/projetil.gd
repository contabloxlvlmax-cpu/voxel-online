class_name Projetil
extends Node3D
## Flecha, bola de fogo, martelo... Se "autor" for nulo, é só visual (projétil de outro jogador).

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
var _percorrido := 0.0
var _atingidos := {}
var _malha: MeshInstance3D

func _ready() -> void:
	_malha = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(tamanho, tamanho, tamanho * 1.8)
	_malha.mesh = b
	_malha.material_override = Dados.mat(cor, true)
	add_child(_malha)
	if dir.length() > 0.01:
		rotation.y = atan2(dir.x, dir.z)

func _process(delta: float) -> void:
	var passo := vel * delta
	global_position += dir * passo
	_percorrido += passo
	_malha.rotation.z += delta * 12.0
	if autor != null and is_instance_valid(autor):
		for i in mundo.inimigos.values():
			if i.morto or _atingidos.has(i.id):
				continue
			var d := Vector2(i.global_position.x - global_position.x, i.global_position.z - global_position.z).length()
			if d < 0.6 + tamanho:
				if raio_impacto > 0.0:
					var chao := Vector3(global_position.x, 0.05, global_position.z)
					mundo.efeito("anel", chao, raio_impacto, cor)
					mundo.dano_em_area(autor, chao, raio_impacto, dano, atordoa)
					queue_free()
					return
				_atingidos[i.id] = true
				mundo.acertar(autor, i, dano, atordoa)
				mundo.efeito("faisca", global_position, 0.4, cor, false)
				if not perfura:
					queue_free()
					return
	if _percorrido >= alcance:
		queue_free()
