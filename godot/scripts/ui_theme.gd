class_name UITheme
## Tema visual de la interfaz (botones, ventanas, campos), armado en código.

const BG := Color("#170d24")
const PANEL := Color("#221634")
const BTN := Color("#34254f")
const BTN_HOVER := Color("#47346c")
const BTN_PRESS := Color("#291c40")
const HOT := Color("#ffd166")
const WARN := Color("#ff4d6d")
const INK := Color("#fff7e8")
const MUTED := Color("#c9b8e6")
const TITLE_FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const BODY_FONT := preload("res://fonts/Nunito.ttf")

static func body(weight := 700) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = BODY_FONT
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f

static func box(col: Color, r := 14, border := 0, bcol := Color(1, 1, 1, 0.12), pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(r)
	s.anti_aliasing = true
	if border:
		s.set_border_width_all(border)
		s.border_color = bcol
	s.content_margin_left = pad + 4
	s.content_margin_right = pad + 4
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s

static func _btn(t: Theme, type: String, bg: Color, hover: Color, press: Color, fg: Color) -> void:
	t.set_stylebox("normal", type, box(bg, 12, 0, Color.WHITE, 8))
	t.set_stylebox("hover", type, box(hover, 12, 0, Color.WHITE, 8))
	t.set_stylebox("pressed", type, box(press, 12, 0, Color.WHITE, 8))
	t.set_stylebox("hover_pressed", type, box(press, 12, 0, Color.WHITE, 8))
	t.set_stylebox("disabled", type, box(Color(bg, 0.35), 12, 0, Color.WHITE, 8))
	t.set_stylebox("focus", type, box(Color(0, 0, 0, 0), 14, 3, Color("#ffd400"), 8))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(k, type, fg)
	t.set_color("font_disabled_color", type, Color(fg, 0.4))

static func make() -> Theme:
	var t := Theme.new()
	t.default_font = body(700)
	t.default_font_size = 17
	_btn(t, "Button", BTN, BTN_HOVER, BTN_PRESS, INK)
	t.set_type_variation("HotButton", "Button")
	_btn(t, "HotButton", HOT, HOT.lightened(0.15), HOT.darkened(0.15), Color("#2a1300"))
	t.set_type_variation("WarnButton", "Button")
	_btn(t, "WarnButton", WARN, WARN.lightened(0.15), WARN.darkened(0.15), Color.WHITE)
	t.set_type_variation("CatchButton", "Button")
	_btn(t, "CatchButton", Color("#3dffb5"), Color("#7dffd0"), Color("#2bd896"), Color("#06281c"))
	t.set_type_variation("OnButton", "Button")
	_btn(t, "OnButton", Color("#5b3f8c"), Color("#6e4fa6"), Color("#4a3373"), HOT)
	t.set_type_variation("FlatButton", "Button")
	_btn(t, "FlatButton", Color(0, 0, 0, 0), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.04), INK)
	t.set_constant("h_separation", "Button", 6)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 22, 2, Color(1, 1, 1, 0.12), 18))
	t.set_type_variation("Pill", "PanelContainer")
	t.set_stylebox("panel", "Pill", box(Color(0, 0, 0, 0.45), 999, 0, Color.WHITE, 4))
	t.set_type_variation("Row", "PanelContainer")
	t.set_stylebox("panel", "Row", box(Color(1, 1, 1, 0.05), 12, 0, Color.WHITE, 6))
	t.set_type_variation("TipPanel", "PanelContainer")
	t.set_stylebox("panel", "TipPanel", box(Color("#0f0a18f0"), 12, 2, HOT, 8))
	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font("bold_font", "RichTextLabel", body(900))
	t.set_font("normal_font", "RichTextLabel", body(600))
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", TITLE_FONT)
	t.set_font_size("font_size", "Title", 34)
	t.set_color("font_color", "Title", HOT)
	t.set_color("font_outline_color", "Title", Color("#2a1300"))
	t.set_constant("outline_size", "Title", 6)
	t.set_type_variation("Small", "Label")
	t.set_font_size("font_size", "Small", 14)
	t.set_color("font_color", "Small", MUTED)
	t.set_type_variation("H3", "Label")
	t.set_font("font", "H3", TITLE_FONT)
	t.set_font_size("font_size", "H3", 22)
	t.set_color("font_color", "H3", Color("#ffb4c6"))
	var le := box(Color("#0f0a18"), 10, 2, Color(1, 1, 1, 0.15), 8)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", box(Color("#0f0a18"), 10, 2, HOT, 8))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(MUTED, 0.6))
	t.set_font_size("font_size", "LineEdit", 18)
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(k, "OptionButton", box(BTN if k != "hover" else BTN_HOVER, 10, 0, Color.WHITE, 8))
	t.set_stylebox("panel", "PopupMenu", box(PANEL, 10, 2, Color(1, 1, 1, 0.15), 6))
	t.set_stylebox("hover", "PopupMenu", box(BTN_HOVER, 8, 0, Color.WHITE, 4))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", HOT)
	t.set_stylebox("panel", "TooltipPanel", box(Color("#0f0a18"), 8, 1, HOT, 6))
	t.set_stylebox("scroll", "VScrollBar", box(Color(1, 1, 1, 0.06), 6, 0, Color.WHITE, 2))
	t.set_stylebox("grabber", "VScrollBar", box(Color(1, 1, 1, 0.3), 6, 0, Color.WHITE, 2))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(Color(1, 1, 1, 0.45), 6, 0, Color.WHITE, 2))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(HOT, 6, 0, Color.WHITE, 2))
	return t
