class_name Minimapa
extends Control
## Minimapa redondo (norte para cima): desenhado a partir das letras do mapa.
## Pontos: vermelho = monstro, azul = outro jogador, amarelo = NPC, seta branca = você.

const MARGEM := 40
var mundo: Node = null
var zoom := 4.0
var _tex: ImageTexture
var _origem := Vector3.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec2 centro;
uniform float raio;
varying vec2 pos;
void vertex() { pos = VERTEX; }
void fragment() { if (distance(pos, centro) > raio) { discard; } }
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	material = m

func preparar(montador: MontadorMapa) -> void:
	var img := montador.imagem_minimapa()
	var grande := Image.create(img.get_width() + MARGEM * 2, img.get_height() + MARGEM * 2, false, Image.FORMAT_RGBA8)
	grande.fill(Color("#0c1a12"))
	grande.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(MARGEM, MARGEM))
	_tex = ImageTexture.create_from_image(grande)
	_origem = montador.origem

func _process(_d: float) -> void:
	queue_redraw()

func _para_mapa(p: Vector3) -> Vector2:
	return Vector2(p.x - _origem.x + MARGEM, p.z - _origem.z + MARGEM)

func _draw() -> void:
	var r: float = min(size.x, size.y) * 0.5
	var c := size * 0.5
	(material as ShaderMaterial).set_shader_parameter("centro", c)
	(material as ShaderMaterial).set_shader_parameter("raio", r)
	draw_circle(c, r, Color("#0c1a12"))
	if _tex == null or mundo == null or mundo.jogador_local == null:
		return
	var eu: Vector2 = _para_mapa(mundo.jogador_local.global_position)
	var meia := r / zoom
	draw_texture_rect_region(_tex, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(eu - Vector2(meia, meia), Vector2(meia, meia) * 2.0))
	for i in mundo.inimigos.values():
		if not i.morto:
			draw_circle(c + (_para_mapa(i.global_position) - eu) * zoom, 2.6, Color("#ff4040"))
	for id in mundo.jogadores:
		var j = mundo.jogadores[id]
		if j != mundo.jogador_local:
			draw_circle(c + (_para_mapa(j.global_position) - eu) * zoom, 3.2, Color("#40c0ff"))
	for n in mundo.npcs:
		draw_circle(c + (_para_mapa(n["no"].global_position) - eu) * zoom, 3.5, Color("#ffd040"))
	var a: float = mundo.jogador_local.visual.rotation.y
	var d := Vector2(sin(a), cos(a))
	var lado := Vector2(d.y, -d.x)
	draw_colored_polygon(PackedVector2Array([c + d * 8, c - d * 5 + lado * 5, c - d * 2, c - d * 5 - lado * 5]), Color.WHITE)

## Moldura dourada com o "N" (fica por cima do mapa, sem a máscara redonda).
class Moldura extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r: float = min(size.x, size.y) * 0.5
		var c := size * 0.5
		draw_arc(c, r + 3, 0, TAU, 64, Color("#2a1a08"), 6.0)
		draw_arc(c, r + 1, 0, TAU, 64, UI.DOURADO, 4.0)
		draw_arc(c, r + 6, 0, TAU, 64, UI.DOURADO.darkened(0.3), 2.0)
		var topo := c + Vector2(0, -r - 2)
		draw_circle(topo, 11, Color("#2a1a08"))
		draw_circle(topo, 9, UI.DOURADO)
		var f := ThemeDB.fallback_font
		draw_string(f, topo + Vector2(-10, 6), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 16, Color("#2a1a08"))
