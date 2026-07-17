class_name UIKit
## Shared colors and small factory helpers for code-built UI.

const BG := Color("0a0e1a")
const PANEL := Color("141a2e")
const PANEL_BORDER := Color("2a3352")
const ACCENT := Color("6ee7ff")
const TEXT := Color("cdd6f4")
const DIM := Color("7a86a8")
const GOOD := Color("7ce38b")
const BAD := Color("ff7a7a")
const WARN := Color("ffd166")

const TYPE_COLORS := {
	"start": Color("7ce38b"),
	"end": Color("ffd166"),
	"planet": Color("6ee7ff"),
	"station": Color("c792ea"),
	"colony": Color("f28fad"),
	"depot": Color("ffa657"),
}

static func label(text: String, size := 16, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func title(text: String, size := 32) -> Label:
	var l := label(text, size, ACCENT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func wrap_label(text: String, size := 16, color := TEXT) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(480, 0)
	return l

static func button(text: String, size := 16) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("1d2540")
	normal.border_color = Color("39466e")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.set_content_margin_all(10)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color("2a355e")
	hover.border_color = ACCENT
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = Color("121830")
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color("10152a")
	disabled.border_color = Color("222a44")
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", DIM)
	return b

static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.border_color = PANEL_BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", sb)
	return p
