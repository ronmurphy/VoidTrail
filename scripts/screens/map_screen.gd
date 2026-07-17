extends Control
## Star map: pick the next waypoint. Nodes are drawn directly; clicks hit-test them.

const NODE_R := 15.0
const CLICK_R := 26.0

const DEAL_LABELS := {
	"start": "Home dock",
	"end": "Journey's end",
	"planet": "Cheap rations",
	"station": "Cheap modules",
	"colony": "Cheap repairs",
	"depot": "Cheap fuel",
}

var main
var msg_label: Label
var hover_id := -1
var tooltip: PanelContainer
var tooltip_label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)
	var bar := UIKit.panel()
	vbox.add_child(bar)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	bar.add_child(hb)
	msg_label = UIKit.label("Crew of %d eats %d rations a day  ·  jumps cost %d fuel  ·  click a highlighted waypoint." % [
		GameState.alive_crew().size(), GameState.food_upkeep(), GameState.jump_cost()], 15, UIKit.DIM)
	msg_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(msg_label)
	var dock := UIKit.button("Return to Dock")
	dock.pressed.connect(func(): main.show_station())
	hb.add_child(dock)
	tooltip = UIKit.panel()
	tooltip.visible = false
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_label = UIKit.label("", 14)
	tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip.add_child(tooltip_label)
	add_child(tooltip)
	_check_stranded()

func _check_stranded() -> void:
	if GameState.fuel >= GameState.jump_cost():
		return
	if GameState.doomed_at_dock():
		msg_label.text = "The ledger doesn't close — no amount of trading gets you to jump range. The Trail ends at %s." % GameState.current_node()["name"]
		msg_label.add_theme_color_override("font_color", UIKit.BAD)
	else:
		msg_label.text = "Not enough fuel to jump — return to dock and buy more."
		msg_label.add_theme_color_override("font_color", UIKit.WARN)

func _process(_delta: float) -> void:
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var id := _node_at(event.position)
		if id != hover_id:
			hover_id = id
			_update_tooltip()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _node_at(event.position)
		if id < 0:
			return
		if not id in GameState.current_node()["edges"]:
			msg_label.text = "Out of jump range — you can only reach highlighted waypoints."
			msg_label.add_theme_color_override("font_color", UIKit.WARN)
			return
		if GameState.fuel < GameState.jump_cost():
			msg_label.text = "Not enough fuel to jump (need %d). Return to dock to buy more." % GameState.jump_cost()
			msg_label.add_theme_color_override("font_color", UIKit.BAD)
			return
		main.begin_travel(id)

func _update_tooltip() -> void:
	if hover_id < 0:
		tooltip.visible = false
		return
	var n := GameState.node_by_id(hover_id)
	var lines := ["%s — %s" % [n["name"], n["type"].capitalize()], DEAL_LABELS[n["type"]]]
	if hover_id in GameState.current_node()["edges"]:
		var est := GameState.estimated_days(hover_id)
		var rations: int = est * GameState.food_upkeep()
		var exact: bool = GameState.module_tier("scanner") >= 2
		var mark := "" if exact else "~"
		lines.append("Est. trip: %s%d days  ·  %s%d rations" % [mark, est, mark, rations])
		lines.append("Jump cost: %d fuel" % GameState.jump_cost())
	elif n["id"] != GameState.current_node_id:
		lines.append("Out of jump range")
	tooltip_label.text = "\n".join(lines)
	tooltip.visible = true
	tooltip.reset_size()
	var np := _node_pos(n)
	# Below the node in the top half, above it in the bottom half,
	# so it never sits on the node's own name label.
	var p := np + Vector2(24.0, 26.0)
	if np.y > size.y * 0.5:
		p.y = np.y - tooltip.size.y - 26.0
	if p.x + tooltip.size.x + 20.0 > size.x:
		p.x = np.x - tooltip.size.x - 24.0
	tooltip.position = p

func _node_at(pos: Vector2) -> int:
	for n in GameState.map_data["nodes"]:
		if pos.distance_to(_node_pos(n)) <= CLICK_R:
			return n["id"]
	return -1

func _node_pos(n: Dictionary) -> Vector2:
	var w := size.x - 200.0
	var h := size.y - 190.0
	var p: Vector2 = n["pos"]
	return Vector2(100.0 + w * p.x / MapGen.FIELD_W, 70.0 + h * p.y / MapGen.FIELD_H)

func _draw() -> void:
	var nodes: Array = GameState.map_data["nodes"]
	var cur: Dictionary = GameState.current_node()
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 300.0)
	for n in nodes:
		var from := _node_pos(n)
		for eid in n["edges"]:
			draw_line(from, _node_pos(nodes[eid]), Color(1, 1, 1, 0.10), 1.5)
	for eid in cur["edges"]:
		draw_line(_node_pos(cur), _node_pos(nodes[eid]), Color(UIKit.ACCENT, 0.35 + 0.25 * pulse), 2.0)
	var font := get_theme_default_font()
	for n in nodes:
		var p := _node_pos(n)
		var tcol: Color = UIKit.TYPE_COLORS[n["type"]]
		var reachable: bool = n["id"] in cur["edges"]
		var fill := Color("1d2540")
		if n["visited"]:
			fill = Color("2a3352")
		draw_circle(p, NODE_R, fill)
		var ring := Color(tcol, 0.4 if not (reachable or n["id"] == cur["id"]) else 1.0)
		draw_arc(p, NODE_R, 0, TAU, 32, ring, 2.0)
		if n["id"] == cur["id"]:
			draw_arc(p, NODE_R + 6.0, 0, TAU, 32, UIKit.GOOD, 2.0)
		elif reachable:
			draw_arc(p, NODE_R + 5.0 + 2.0 * pulse, 0, TAU, 32, Color(UIKit.ACCENT, 0.7), 1.5)
		var name_col := UIKit.TEXT if (reachable or n["id"] == cur["id"]) else UIKit.DIM
		draw_string(font, p + Vector2(-60, NODE_R + 18), n["name"], HORIZONTAL_ALIGNMENT_CENTER, 120, 13, name_col)
		draw_string(font, p + Vector2(-60, NODE_R + 33), n["type"].capitalize(), HORIZONTAL_ALIGNMENT_CENTER, 120, 11, Color(tcol, 0.8))
