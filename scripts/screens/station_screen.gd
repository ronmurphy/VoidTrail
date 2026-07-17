extends Control
## Docked at a waypoint: trade supplies, repair, treat crew, install modules.
## Each waypoint type gives one better-than-usual deal.

const TYPE_INFO := {
	"start": {"label": "Home Dock", "flavor": "Harbor's End. The last place that still feels like somewhere. Spend your scrap wisely — prices only get worse from here.", "deal": ""},
	"planet": {"label": "Planet", "flavor": "Green fields under a strange sun. Rations are cheap here.", "deal": "food"},
	"station": {"label": "Star Station", "flavor": "A slow-spinning ring of traders and engineers. Ship modules run cheaper.", "deal": "module"},
	"colony": {"label": "Asteroid Colony", "flavor": "Tunnels full of drill-dust and good welders. Repairs run cheaper.", "deal": "repair"},
	"depot": {"label": "Fuel Depot", "flavor": "A refinery hulk bleeding light into the dark. Fuel is cheap here.", "deal": "fuel"},
}

var main
var node: Dictionary
var trade_box: VBoxContainer
var crew_box: VBoxContainer
var diagram: ShipDiagram
var settle_btn: Button
var settle_armed := false
var doom_label: Label

func _ready() -> void:
	node = GameState.current_node()
	var info: Dictionary = TYPE_INFO[node["type"]]
	if not node.has("shop"):
		node["shop"] = _make_shop()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	center.add_child(root)
	root.add_child(UIKit.title("%s — %s" % [node["name"], info["label"]], 26))
	var fl := UIKit.wrap_label(info["flavor"], 15, UIKit.DIM)
	fl.custom_minimum_size = Vector2(760, 0)
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(fl)
	doom_label = UIKit.wrap_label("", 15, UIKit.BAD)
	doom_label.custom_minimum_size = Vector2(760, 0)
	doom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	doom_label.visible = false
	root.add_child(doom_label)
	if node.get("pay", 0) > 0:
		var pay := UIKit.label("Dock contracts pay out %d scrap for the delivery." % node["pay"], 15, UIKit.GOOD)
		pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(pay)
	diagram = ShipDiagram.new()
	root.add_child(diagram)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	root.add_child(cols)
	var left := UIKit.panel()
	cols.add_child(left)
	trade_box = VBoxContainer.new()
	trade_box.add_theme_constant_override("separation", 8)
	trade_box.custom_minimum_size = Vector2(380, 0)
	left.add_child(trade_box)
	var right := UIKit.panel()
	cols.add_child(right)
	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 8)
	right_box.custom_minimum_size = Vector2(360, 0)
	right.add_child(right_box)
	right_box.add_child(UIKit.label("CREW", 14, UIKit.DIM))
	crew_box = VBoxContainer.new()
	crew_box.add_theme_constant_override("separation", 6)
	right_box.add_child(crew_box)
	var depart := UIKit.button("Set Course", 16)
	depart.pressed.connect(func(): main.show_map())
	root.add_child(depart)
	if node["type"] != "start":
		settle_btn = UIKit.button("Settle at %s — end the run" % node["name"], 12)
		settle_btn.pressed.connect(_on_settle)
		root.add_child(settle_btn)
	GameState.state_changed.connect(_refresh)
	_refresh()

func _make_shop() -> Dictionary:
	var offers := []
	var slots := ModuleCatalog.CATALOG.keys()
	slots.shuffle()
	for slot in slots:
		if offers.size() >= 2:
			break
		var mod = ModuleCatalog.next_tier(slot, GameState.module_tier(slot))
		if mod != null:
			offers.append({"slot": slot, "mod": mod, "bought": false})
	return {"offers": offers}

func _deal() -> String:
	return TYPE_INFO[node["type"]]["deal"]

func _refresh() -> void:
	var doomed: bool = node["type"] != "start" and GameState.doomed_at_dock()
	doom_label.visible = doomed
	if doomed:
		doom_label.text = "Even trading every last scrap for fuel won't reach jump range. This ship isn't leaving %s — but there's honest work here. You could settle." % node["name"]
	_clear(trade_box)
	trade_box.add_child(UIKit.label("SUPPLIES", 14, UIKit.DIM))
	var food_amt := 8 if _deal() == "food" else 4
	var fuel_amt := 4 if _deal() == "fuel" else 2
	var repair_amt := 12 if _deal() == "repair" else 6
	_trade_button("Buy %d rations" % food_amt, 2, {"food": food_amt})
	_trade_button("Buy %d fuel" % fuel_amt, 2, {"fuel": fuel_amt})
	var full := GameState.hull >= GameState.max_hull
	_trade_button("Repair %d hull" % repair_amt, 3, {"hull": repair_amt}, full)
	var healthy := true
	for c in GameState.alive_crew():
		if c["sick"] or c["health"] < GameState.MAX_CREW_HEALTH:
			healthy = false
	_action_button("Medbay: treat the crew", 3, _medbay, healthy)
	trade_box.add_child(UIKit.label("OUTFITTER", 14, UIKit.DIM))
	var offers: Array = node["shop"]["offers"]
	if offers.is_empty():
		trade_box.add_child(UIKit.label("Nothing on the racks today.", 14, UIKit.DIM))
	for offer in offers:
		var mod: Dictionary = offer["mod"]
		var price := _module_price(mod)
		if offer["bought"]:
			trade_box.add_child(UIKit.label("Installed: %s" % mod["name"], 14, UIKit.GOOD))
			continue
		var owned_tier: int = GameState.module_tier(offer["slot"])
		var b := UIKit.button("%s [%s] — %d scrap\n%s" % [
			mod["name"], ModuleCatalog.SLOT_LABELS[offer["slot"]], price, mod["desc"]], 14)
		b.disabled = GameState.scrap < price or owned_tier >= int(mod["tier"])
		b.pressed.connect(_buy_module.bind(offer, price))
		trade_box.add_child(b)
	if doomed:
		var any_tier := false
		for slot in ModuleCatalog.CATALOG:
			if GameState.module_tier(slot) > 0:
				any_tier = true
		if any_tier:
			trade_box.add_child(UIKit.label("SALVAGE", 14, UIKit.BAD))
			trade_box.add_child(UIKit.label("The yard will strip working modules. Poorly paid, but it's fuel money.", 13, UIKit.DIM))
			for slot in ["engine", "weapon", "scanner", "plating"]:
				var tier: int = GameState.module_tier(slot)
				if tier <= 0:
					continue
				var cur_mod: Dictionary = GameState.modules[slot]
				var lower: Dictionary = ModuleCatalog.CATALOG[slot][tier - 1]
				var sb := UIKit.button("Sell %s (back to %s) — +%d scrap" % [
					cur_mod["name"], lower["name"], GameState.SALVAGE_VALUE], 14)
				sb.pressed.connect(func(): GameState.sell_module_tier(slot))
				trade_box.add_child(sb)
	_refresh_readouts()

func _module_price(mod: Dictionary) -> int:
	var price: int = mod["cost"]
	if _deal() == "module":
		price = int(ceil(price * 0.75))
	return price

func _trade_button(label: String, cost: int, fx: Dictionary, extra_disable := false) -> void:
	var b := UIKit.button("%s — %d scrap" % [label, cost], 14)
	b.disabled = GameState.scrap < cost or extra_disable
	b.pressed.connect(func():
		if GameState.scrap >= cost:
			GameState.spend(cost)
			GameState.apply_effects(fx))
	trade_box.add_child(b)

func _action_button(label: String, cost: int, action: Callable, extra_disable := false) -> void:
	var b := UIKit.button("%s — %d scrap" % [label, cost], 14)
	b.disabled = GameState.scrap < cost or extra_disable
	b.pressed.connect(action)
	trade_box.add_child(b)

func _on_settle() -> void:
	if not settle_armed:
		settle_armed = true
		settle_btn.text = "The Trail ends here for good. Click again to confirm."
		return
	main.settle()

func _medbay() -> void:
	if GameState.scrap < 3:
		return
	GameState.spend(3)
	for c in GameState.alive_crew():
		c["sick"] = false
		c["health"] = mini(GameState.MAX_CREW_HEALTH, c["health"] + 3)
	GameState.state_changed.emit()

func _buy_module(offer: Dictionary, price: int) -> void:
	if GameState.scrap < price or offer["bought"]:
		return
	GameState.spend(price)
	offer["bought"] = true
	GameState.install_module(offer["slot"], offer["mod"])

func _refresh_readouts() -> void:
	diagram.queue_redraw()
	_clear(crew_box)
	for c in GameState.crew:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		var face := TextureRect.new()
		face.texture = load(c["portrait"])
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2(44, 44)
		hb.add_child(face)
		var text := ""
		var color := UIKit.TEXT
		if c["dead"]:
			face.modulate = Color(0.35, 0.35, 0.35)
			text = "%s — lost to the Trail" % c["name"]
			color = UIKit.DIM
		else:
			var bar := "#".repeat(c["health"]) + "-".repeat(GameState.MAX_CREW_HEALTH - c["health"])
			var tag := "  [sick]" if c["sick"] else ""
			text = "%s\n[%s] %d/%d%s" % [c["name"], bar, c["health"], GameState.MAX_CREW_HEALTH, tag]
			if c["sick"]:
				color = UIKit.WARN
		var lbl := UIKit.label(text, 13, color)
		hb.add_child(lbl)
		crew_box.add_child(hb)

func _clear(container: Control) -> void:
	while container.get_child_count() > 0:
		var c := container.get_child(0)
		container.remove_child(c)
		c.queue_free()

## The ship with callout labels on its installed modules — the mockup's
## centerpiece, drawn live from the real ship texture and module state.
class ShipDiagram extends Control:
	const MK := ["I", "II", "III"]
	var tex: Texture2D

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		custom_minimum_size = Vector2(780, 112)
		tex = load(GameState.ship_art)

	func _draw() -> void:
		var w := tex.get_width() * 0.8
		var h := tex.get_height() * 0.8
		var rect := Rect2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5, w, h)
		draw_texture_rect(tex, rect, false)
		var font := get_theme_default_font()
		_callout(font, rect, "engine", Vector2(0.08, 0.35), size.x * 0.12, true)
		_callout(font, rect, "weapon", Vector2(0.42, 0.78), size.x * 0.16, false)
		_callout(font, rect, "scanner", Vector2(0.72, 0.28), size.x * 0.87, true)
		_callout(font, rect, "plating", Vector2(0.6, 0.62), size.x * 0.84, false)

	func _callout(font: Font, rect: Rect2, slot: String, anchor_frac: Vector2, label_x: float, above: bool) -> void:
		var mod: Dictionary = GameState.modules[slot]
		var tier: int = mod["tier"]
		var col: Color = UIKit.ACCENT if tier > 0 else UIKit.DIM
		var a := rect.position + Vector2(rect.size.x * anchor_frac.x, rect.size.y * anchor_frac.y)
		var baseline := 18.0 if above else size.y - 6.0
		var line_end := Vector2(label_x, baseline + 6.0 if above else baseline - 16.0)
		draw_line(a, line_end, Color(col, 0.4), 1.0)
		draw_circle(a, 3.0, col)
		var text := "%s — Mk %s" % [mod["name"], MK[tier]]
		draw_string(font, Vector2(label_x - 130.0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, 260, 13, col)
