extends Control
## Title screen.

var main

func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var hero := TextureRect.new()
	hero.texture = load("res://assets/ships/main_ship_1.png")
	hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.custom_minimum_size = Vector2(0, 128)
	box.add_child(hero)
	box.add_child(UIKit.title("VOIDTRAIL", 54))
	var sub := UIKit.label("One ship. One crossing. The void takes the rest.", 18, UIKit.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var lore := UIKit.wrap_label(
		"Beyond the last charted buoy lies the long dark — a chain of half-lit worlds " +
		"between Harbor's End and Terminus Gate. Haulers call it the Trail. " +
		"Keep your tanks wet, your crew fed, and your hull in one piece. " +
		"Most who ride the Trail come back. You've bet everything that you'll be one of them.",
		15, UIKit.TEXT)
	lore.custom_minimum_size = Vector2(560, 0)
	lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lore)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	box.add_child(spacer)
	var btn := UIKit.button("Begin the Crossing", 20)
	btn.pressed.connect(func(): main.start_run())
	box.add_child(btn)
