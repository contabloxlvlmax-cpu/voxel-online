class_name Icones
## Ícones desenhados por código (sem imagens): espada, área, projétil, cura, mochila...
## Uso: Icones.desenhar(self, "espada", centro, raio, cor) dentro de um _draw().
## Uma habilidade pode escolher o ícone pelo campo "icone" no JSON da classe.

const NOMES := ["espada", "area", "projetil", "investida", "cura", "buff", "pocao", "esquiva",
	"mochila", "livro", "estrela", "ferradura", "pata", "pergaminho", "grupo", "chat", "menu", "moeda", "coracao", "gota", "machado"]

## Ícone padrão de cada tipo de habilidade.
static func da_habilidade(h: Dictionary) -> String:
	if h.has("icone"):
		return str(h["icone"])
	match str(h.get("tipo", "")):
		"area": return "area"
		"projetil": return "projetil"
		"investida": return "investida"
		"cura": return "cura"
		"buff": return "buff"
	return "estrela"

static func desenhar(ci: CanvasItem, nome: String, c: Vector2, r: float, cor := Color.WHITE) -> void:
	var claro := cor.lightened(0.45)
	match nome:
		"espada":
			var d := Vector2(1, -1).normalized()
			var n := Vector2(d.y, -d.x)
			var ponta := c + d * r * 0.9
			var base := c - d * r * 0.25
			ci.draw_colored_polygon(PackedVector2Array([base + n * r * 0.16, ponta, base - n * r * 0.16]), claro)
			ci.draw_line(base, ponta, cor.lightened(0.8), r * 0.06)
			ci.draw_line(base + n * r * 0.38, base - n * r * 0.38, Color("#e0a030"), r * 0.14)
			ci.draw_line(base, c - d * r * 0.7, Color("#6a3a1a"), r * 0.16)
			ci.draw_circle(c - d * r * 0.75, r * 0.1, Color("#e0a030"))
		"machado":
			ci.draw_line(c + Vector2(-r * 0.6, r * 0.7), c + Vector2(r * 0.5, -r * 0.6), Color("#6a3a1a"), r * 0.14)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.1, -r * 0.8), c + Vector2(r * 0.85, -r * 0.4), c + Vector2(r * 0.55, r * 0.15), c + Vector2(r * 0.25, -r * 0.2)]), claro)
		"area":
			ci.draw_arc(c, r * 0.5, 0, TAU, 24, claro, r * 0.12)
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2.from_angle(a) * r * 0.62, c + Vector2.from_angle(a) * r * 0.92, claro, r * 0.1)
			ci.draw_circle(c, r * 0.2, Color.WHITE)
		"projetil":
			for i in 3:
				var y := (i - 1) * r * 0.28
				ci.draw_line(c + Vector2(-r * 0.85, y + r * 0.15), c + Vector2(-r * 0.1, y * 0.4), Color(claro, 0.6), r * 0.09)
			ci.draw_circle(c + Vector2(r * 0.25, 0), r * 0.42, cor)
			ci.draw_circle(c + Vector2(r * 0.25, 0), r * 0.26, claro)
			ci.draw_circle(c + Vector2(r * 0.15, -r * 0.1), r * 0.1, Color.WHITE)
		"investida", "esquiva":
			for i in 2:
				var x := (i - 0.5) * r * 0.55
				ci.draw_polyline(PackedVector2Array([c + Vector2(x - r * 0.25, -r * 0.5), c + Vector2(x + r * 0.25, 0), c + Vector2(x - r * 0.25, r * 0.5)]), claro, r * 0.18)
		"cura":
			ci.draw_rect(Rect2(c - Vector2(r * 0.17, r * 0.65), Vector2(r * 0.34, r * 1.3)), claro)
			ci.draw_rect(Rect2(c - Vector2(r * 0.65, r * 0.17), Vector2(r * 1.3, r * 0.34)), claro)
		"buff":
			var pts := PackedVector2Array([c + Vector2(0, -r * 0.8), c + Vector2(r * 0.65, -r * 0.5), c + Vector2(r * 0.55, r * 0.25), c + Vector2(0, r * 0.8), c + Vector2(-r * 0.55, r * 0.25), c + Vector2(-r * 0.65, -r * 0.5)])
			ci.draw_colored_polygon(pts, cor.darkened(0.1))
			ci.draw_polyline(pts + PackedVector2Array([pts[0]]), claro, r * 0.1)
			ci.draw_line(c + Vector2(0, -r * 0.45), c + Vector2(0, r * 0.45), claro, r * 0.12)
			ci.draw_line(c + Vector2(-r * 0.3, -r * 0.05), c + Vector2(r * 0.3, -r * 0.05), claro, r * 0.12)
		"pocao", "gota":
			var vidro := Color("#e83a4a") if nome == "pocao" else cor
			ci.draw_circle(c + Vector2(0, r * 0.25), r * 0.5, vidro)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.16, -r * 0.6), Vector2(r * 0.32, r * 0.5)), Color(0.85, 0.9, 1.0, 0.9))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.22, -r * 0.75), Vector2(r * 0.44, r * 0.16)), Color("#8a5a2a"))
			ci.draw_circle(c + Vector2(-r * 0.18, r * 0.1), r * 0.12, Color(1, 1, 1, 0.7))
		"mochila":
			ci.draw_rect(Rect2(c - Vector2(r * 0.55, r * 0.4), Vector2(r * 1.1, r * 1.1)), Color("#b87a3a"))
			ci.draw_rect(Rect2(c - Vector2(r * 0.55, r * 0.55), Vector2(r * 1.1, r * 0.45)), Color("#8a5a2a"))
			ci.draw_arc(c + Vector2(0, -r * 0.55), r * 0.3, PI, TAU, 12, Color("#5a3a1a"), r * 0.1)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.1, -r * 0.2), Vector2(r * 0.2, r * 0.2)), Color("#f0c040"))
		"livro":
			ci.draw_rect(Rect2(c - Vector2(r * 0.6, r * 0.7), Vector2(r * 1.2, r * 1.4)), Color("#8a3ab0"))
			ci.draw_rect(Rect2(c - Vector2(r * 0.45, r * 0.55), Vector2(r * 0.9, r * 1.1)), Color("#c070e0"))
			_estrela(ci, c, r * 0.35, Color("#ffe060"))
		"estrela":
			ci.draw_circle(c, r * 0.75, Color(cor, 0.35))
			_estrela(ci, c, r * 0.7, Color("#ffd040"))
		"ferradura":
			ci.draw_arc(c + Vector2(0, -r * 0.05), r * 0.55, PI * 0.95, TAU + PI * 0.05, 16, Color("#c8a060"), r * 0.28)
			ci.draw_line(c + Vector2(-r * 0.55, -r * 0.05), c + Vector2(-r * 0.55, r * 0.6), Color("#c8a060"), r * 0.28)
			ci.draw_line(c + Vector2(r * 0.55, -r * 0.05), c + Vector2(r * 0.55, r * 0.6), Color("#c8a060"), r * 0.28)
		"pata":
			ci.draw_circle(c + Vector2(0, r * 0.25), r * 0.38, Color("#f0c070"))
			for i in 4:
				var a: float = lerpf(-2.5, -0.65, i / 3.0)
				ci.draw_circle(c + Vector2.from_angle(a) * r * 0.62 + Vector2(0, r * 0.1), r * 0.17, Color("#f0c070"))
		"pergaminho":
			ci.draw_rect(Rect2(c - Vector2(r * 0.5, r * 0.6), Vector2(r * 1.0, r * 1.2)), Color("#e8d4a0"))
			ci.draw_rect(Rect2(c - Vector2(r * 0.62, r * 0.72), Vector2(r * 1.24, r * 0.2)), Color("#b8945a"))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.62, r * 0.52), Vector2(r * 1.24, r * 0.2)), Color("#b8945a"))
			for i in 3:
				ci.draw_line(c + Vector2(-r * 0.3, -r * 0.25 + i * r * 0.25), c + Vector2(r * 0.3, -r * 0.25 + i * r * 0.25), Color("#7a5a3a"), r * 0.07)
		"grupo":
			for x in [-0.32, 0.32]:
				ci.draw_circle(c + Vector2(r * x, -r * 0.3), r * 0.22, Color("#f0c070"))
				ci.draw_circle(c + Vector2(r * x, r * 0.35), r * 0.32, Color("#f0c070"))
		"chat":
			ci.draw_rect(Rect2(c - Vector2(r * 0.7, r * 0.55), Vector2(r * 1.4, r * 0.95)), Color("#f0c070"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, r * 0.38), c + Vector2(-r * 0.5, r * 0.75), c + Vector2(0, r * 0.38)]), Color("#f0c070"))
			for i in 3:
				ci.draw_circle(c + Vector2((i - 1) * r * 0.35, -r * 0.08), r * 0.09, Color("#5a3a1a"))
		"menu":
			for i in 3:
				ci.draw_line(c + Vector2(-r * 0.55, (i - 1) * r * 0.4), c + Vector2(r * 0.55, (i - 1) * r * 0.4), claro, r * 0.16)
		"moeda":
			ci.draw_circle(c, r, Color("#e0a020"))
			ci.draw_circle(c, r * 0.75, Color("#ffd040"))
			ci.draw_rect(Rect2(c - Vector2(r * 0.12, r * 0.4), Vector2(r * 0.24, r * 0.8)), Color("#e0a020"))
		"coracao":
			ci.draw_circle(c + Vector2(-r * 0.3, -r * 0.15), r * 0.38, Color("#ff3a4a"))
			ci.draw_circle(c + Vector2(r * 0.3, -r * 0.15), r * 0.38, Color("#ff3a4a"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.68, 0), c + Vector2(r * 0.68, 0), c + Vector2(0, r * 0.75)]), Color("#ff3a4a"))
		_:
			ci.draw_circle(c, r * 0.5, claro)

static func _estrela(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + PI * i / 5.0
		pts.append(c + Vector2.from_angle(a) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(pts, cor)
