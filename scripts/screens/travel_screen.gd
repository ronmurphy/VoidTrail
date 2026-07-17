extends Control
## The travel leg: a scrolling starfield, day ticks that drain rations,
## and random encounters that pause the run until the player chooses.

const DAY_SECONDS := 1.5
const QUIET_LINES := [
	"The void hums against the hull.",
	"Someone wins at cards. Someone always does.",
	"You pass the bones of an older ship. Nobody speaks.",
	"The coffee ran out two jumps ago. Morale holds. Barely.",
	"A distant star flickers. Or maybe blinks.",
	"The engine sings its one long note.",
]

var main
var target_id := 0

var days_total := 4
var day_idx := 0
var day_t := 0.0
var elapsed := 0.0
var arrive_t := 0.0
var mode := "cruise"
var encounter_days: Array = []
var stars: Array = []
var log_lines: Array = []

var status_label: Label
var log_label: Label
var event_layer: Control = null
var choices_box: VBoxContainer
var last_pirate := false
var fight_penalty := 0.0
var ship_tex: Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ship_tex = load(GameState.ship_art)
	days_total = GameState.travel_days(GameState.current_node_id, target_id)
	var chance := GameState.encounter_chance()
	var max_enc := 3 if days_total <= 4 else 4
	for d in range(1, days_total):
		if encounter_days.size() >= max_enc:
			break
		if GameState.rng.randf() < chance:
			encounter_days.append(d)
	for i in 130:
		stars.append({
			"nx": randf(), "ny": randf(),
			"speed": randf_range(0.02, 0.12),
			"r": randf_range(0.6, 1.9),
			"a": randf_range(0.2, 0.8),
		})
	status_label = UIKit.label("", 16, UIKit.DIM)
	status_label.position = Vector2(24, 14)
	add_child(status_label)
	log_label = UIKit.label("", 14, UIKit.DIM)
	add_child(log_label)
	log_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	log_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	log_label.offset_left = 24.0
	log_label.offset_bottom = -84.0
	_log("You cast off toward %s." % GameState.node_by_id(target_id)["name"])

func _process(delta: float) -> void:
	elapsed += delta
	if mode == "cruise":
		day_t += delta
		if day_t >= DAY_SECONDS:
			day_t = 0.0
			day_idx += 1
			_on_day()
	elif mode == "arriving":
		arrive_t += delta
		if arrive_t > 0.9:
			mode = "done"
			main.arrive(target_id)
	if mode != "done":
		status_label.text = "En route to %s — day %d of %d" % [
			GameState.node_by_id(target_id)["name"], mini(day_idx + 1, days_total), days_total]
	queue_redraw()

func _on_day() -> void:
	for l in GameState.pass_day():
		_log(l)
	var defeat := GameState.check_defeat()
	if defeat != "":
		mode = "done"
		main.show_end(false, defeat)
		return
	if day_idx >= days_total:
		_log("You make dock at %s." % GameState.node_by_id(target_id)["name"])
		mode = "arriving"
	elif day_idx in encounter_days:
		_start_encounter()
	else:
		var incident := Encounters.roll_incident(GameState, last_pirate)
		if incident.size() > 0:
			last_pirate = false
			GameState.stats["incidents"] += 1
			for l in incident:
				_log(str(l))
			var lost := GameState.check_defeat()
			if lost != "":
				mode = "done"
				main.show_end(false, lost)
		elif GameState.rng.randf() < 0.3:
			_log(QUIET_LINES[GameState.rng.randi_range(0, QUIET_LINES.size() - 1)])

func _log(line: String) -> void:
	log_lines.append(line)
	while log_lines.size() > 6:
		log_lines.pop_front()
	log_label.text = "\n".join(log_lines)

func _start_encounter() -> void:
	mode = "event"
	var enc := Encounters.pick(GameState)
	GameState.stats["encounters"] += 1
	last_pirate = String(enc["id"]).begins_with("pirate")
	fight_penalty = 0.0
	var warning_shot := -1
	if enc.has("ambush") and GameState.rng.randf() < enc["ambush"]["chance"]:
		warning_shot = GameState.rng.randi_range(enc["ambush"]["hull_min"], enc["ambush"]["hull_max"])
		fight_penalty = enc["ambush"]["fight_penalty"]
		GameState.apply_effects({"hull": -warning_shot})
		_log("A warning shot hits the hull (-%d)." % warning_shot)
		var lost := GameState.check_defeat()
		if lost != "":
			mode = "done"
			main.show_end(false, lost)
			return
	event_layer = CenterContainer.new()
	event_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(event_layer)
	var panel := UIKit.panel()
	event_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(540, 0)
	panel.add_child(box)
	box.add_child(UIKit.title(enc["title"], 24))
	if enc.has("art"):
		var art := TextureRect.new()
		art.texture = load(enc["art"])
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(0, 120)
		box.add_child(art)
	box.add_child(UIKit.wrap_label(enc["text"], 16))
	if warning_shot > 0:
		box.add_child(UIKit.wrap_label("%s  (-%d hull)" % [enc["ambush"]["text"], warning_shot], 15, UIKit.WARN))
	choices_box = VBoxContainer.new()
	choices_box.add_theme_constant_override("separation", 8)
	box.add_child(choices_box)
	for choice in enc["choices"]:
		var b := UIKit.button(_choice_label(choice))
		b.disabled = not _can_afford(choice)
		b.pressed.connect(_on_choice.bind(choice))
		choices_box.add_child(b)

func _choice_label(choice: Dictionary) -> String:
	var txt: String = choice["label"]
	var cost: Dictionary = choice.get("cost", {})
	var parts := []
	var shown := {"fuel": "fuel", "food": "rations", "scrap": "scrap"}
	for k in cost:
		parts.append("%d %s" % [cost[k], shown[k]])
	if parts.size() > 0:
		txt += "   (costs %s)" % ", ".join(parts)
	return txt

func _can_afford(choice: Dictionary) -> bool:
	var cost: Dictionary = choice.get("cost", {})
	for k in cost:
		if GameState.get(k) < cost[k]:
			return false
	return true

func _on_choice(choice: Dictionary) -> void:
	var cost: Dictionary = choice.get("cost", {})
	var lines := []
	if not cost.is_empty():
		var neg := {}
		for k in cost:
			neg[k] = -cost[k]
		lines += GameState.apply_effects(neg)
	var result := Encounters.resolve_choice(choice, GameState, fight_penalty)
	if choice.get("fight", false):
		var fight_key := "fights_won" if result["ok"] else "fights_lost"
		GameState.stats[fight_key] += 1
	lines += GameState.apply_effects(result["fx"])
	while choices_box.get_child_count() > 0:
		var c := choices_box.get_child(0)
		choices_box.remove_child(c)
		c.queue_free()
	var out := UIKit.wrap_label(result["text"], 16, UIKit.GOOD if result["ok"] else UIKit.BAD)
	choices_box.add_child(out)
	for l in lines:
		choices_box.add_child(UIKit.label(str(l), 14, UIKit.DIM))
		_log(str(l))
	var cont := UIKit.button("Continue")
	cont.pressed.connect(_end_encounter)
	choices_box.add_child(cont)

func _end_encounter() -> void:
	event_layer.queue_free()
	event_layer = null
	var defeat := GameState.check_defeat()
	if defeat != "":
		mode = "done"
		main.show_end(false, defeat)
		return
	mode = "cruise"

func _progress() -> float:
	return clampf((float(day_idx) + day_t / DAY_SECONDS) / float(days_total), 0.0, 1.0)

func _draw() -> void:
	if size.x <= 0.0:
		return
	for st in stars:
		var x: float = fposmod(st["nx"] - elapsed * st["speed"], 1.0) * size.x
		var y: float = st["ny"] * size.y
		draw_circle(Vector2(x, y), st["r"], Color(1, 1, 1, st["a"]))
	# Destination grows as you close the distance.
	var dest: Dictionary = GameState.node_by_id(target_id)
	var dcol: Color = UIKit.TYPE_COLORS[dest["type"]]
	var dr := 6.0 + 42.0 * _progress()
	var dpos := Vector2(size.x - 80.0, size.y * 0.38)
	draw_circle(dpos, dr, Color(dcol, 0.25))
	draw_circle(dpos, dr * 0.8, Color(dcol, 0.5))
	# The ship (engine glow is baked into the art).
	var sx := size.x * 0.25
	var sy := size.y * 0.5 + sin(elapsed * 1.7) * 8.0
	draw_texture(ship_tex, Vector2(sx - ship_tex.get_width() / 2.0, sy - ship_tex.get_height() / 2.0))
	# Trail strip: the whole leg at a glance, one tick per day.
	var font := get_theme_default_font()
	var ty := size.y - 34.0
	var x0 := 150.0
	var x1 := size.x - 150.0
	draw_line(Vector2(x0, ty), Vector2(x1, ty), Color(1, 1, 1, 0.22), 2.0)
	for d in days_total + 1:
		var tx := lerpf(x0, x1, float(d) / float(days_total))
		draw_line(Vector2(tx, ty - 5), Vector2(tx, ty + 5), Color(1, 1, 1, 0.3), 1.5)
	var origin: Dictionary = GameState.current_node()
	draw_circle(Vector2(x0, ty), 6.0, UIKit.TYPE_COLORS[origin["type"]])
	draw_circle(Vector2(x1, ty), 6.0, dcol)
	draw_string(font, Vector2(x0 - 120, ty + 20), origin["name"], HORIZONTAL_ALIGNMENT_CENTER, 240, 13, UIKit.DIM)
	draw_string(font, Vector2(x1 - 120, ty + 20), dest["name"], HORIZONTAL_ALIGNMENT_CENTER, 240, 13, UIKit.DIM)
	var px := lerpf(x0, x1, _progress())
	var mw := 46.0
	var mh := mw * float(ship_tex.get_height()) / float(ship_tex.get_width())
	draw_texture_rect(ship_tex, Rect2(px - mw * 0.5, ty - mh - 8.0, mw, mh), false)
