class_name UI
## Peças de interface no estilo do jogo (painéis azul-escuro com borda dourada).
## Mude as cores aqui para mudar o visual de todas as telas de uma vez.

const DOURADO := Color(0.88, 0.67, 0.22)
const FUNDO := Color(0.05, 0.07, 0.16, 0.9)
const ROXO := Color(0.72, 0.55, 1.0)

static func tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 20
	return t

static func estilo(bg := FUNDO, borda := DOURADO, largura := 3, raio := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(raio)
	s.set_content_margin_all(12)
	return s

static func painel(bg := FUNDO, borda := DOURADO) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", estilo(bg, borda))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func rotulo(texto: String, tam := 20, cor := Color.WHITE, contorno := 6) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_constant_override("outline_size", contorno)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func barra(cor: Color, altura := 22) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size.y = altura
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0, 0, 0, 0.6)
	fundo.set_corner_radius_all(6)
	fundo.border_color = Color(DOURADO, 0.8)
	fundo.set_border_width_all(2)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = cor
	cheio.set_corner_radius_all(6)
	b.add_theme_stylebox_override("background", fundo)
	b.add_theme_stylebox_override("fill", cheio)
	var l := rotulo("", 15)
	l.name = "Texto"
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	return b

static func botao(texto: String, cor := Color(0.95, 0.64, 0.12), cor_texto := Color(0.18, 0.1, 0.02), tam := 24) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_color_override("font_color", cor_texto)
	b.add_theme_color_override("font_hover_color", cor_texto)
	b.add_theme_color_override("font_pressed_color", cor_texto)
	b.add_theme_color_override("font_focus_color", cor_texto)
	b.add_theme_stylebox_override("normal", estilo(cor, DOURADO.lightened(0.3), 3, 14))
	b.add_theme_stylebox_override("hover", estilo(cor.lightened(0.15), Color.WHITE, 3, 14))
	b.add_theme_stylebox_override("pressed", estilo(cor.darkened(0.2), DOURADO, 3, 14))
	b.add_theme_stylebox_override("focus", estilo(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 14))
	return b
