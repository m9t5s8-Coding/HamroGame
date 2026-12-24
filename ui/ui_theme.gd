class_name UiTheme
## Colours and control styles from GameDesign/16_UI_UX_Design.md.

const INK := Color(0.106, 0.133, 0.22, 0.94)
const BRONZE := Color("c8965a")
const PAPER := Color("f5efe0")
const GOLD := Color("ffd98a")

static var _theme: Theme


static func box(fill: Color, border := BRONZE, width := 2, padding := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(padding)
	return style


static func build() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 24
	_theme.set_stylebox(&"panel", &"PanelContainer", box(INK, BRONZE, 2, 24))
	_theme.set_color(&"font_color", &"Label", PAPER)
	_theme.set_color(&"font_color", &"Button", PAPER)
	_theme.set_color(&"font_focus_color", &"Button", GOLD)
	_theme.set_color(&"font_hover_color", &"Button", GOLD)
	_theme.set_color(&"font_disabled_color", &"Button", Color(PAPER, 0.35))
	var clear := Color(1, 1, 1, 0.05)
	_theme.set_stylebox(&"normal", &"Button", box(clear, Color.TRANSPARENT, 2, 8))
	_theme.set_stylebox(&"disabled", &"Button", box(Color.TRANSPARENT, Color.TRANSPARENT, 2, 8))
	_theme.set_stylebox(&"hover", &"Button", box(Color(1, 1, 1, 0.12), BRONZE, 2, 8))
	_theme.set_stylebox(&"pressed", &"Button", box(Color(1, 1, 1, 0.2), GOLD, 2, 8))
	_theme.set_stylebox(&"focus", &"Button", box(Color.TRANSPARENT, GOLD, 2, 8))
	return _theme
