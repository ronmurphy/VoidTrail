extends Control
## Root screen manager: HUD bar on top, one active screen below it.

const MenuScreen := preload("res://scripts/screens/menu_screen.gd")
const MapScreen := preload("res://scripts/screens/map_screen.gd")
const TravelScreen := preload("res://scripts/screens/travel_screen.gd")
const StationScreen := preload("res://scripts/screens/station_screen.gd")
const EndScreen := preload("res://scripts/screens/end_screen.gd")

var hud: PanelContainer
var hud_values: Dictionary = {}
var holder: Control
var current_screen: Control = null

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = UIKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)
	hud = UIKit.panel()
	var hud_row := HBoxContainer.new()
	hud_row.add_theme_constant_override("separation", 22)
	hud.add_child(hud_row)
	for key in ["day", "fuel", "rations", "hull", "scrap", "crew"]:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		var ic := TextureRect.new()
		ic.texture = load("res://assets/UI/icon_%s.png" % key)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(26, 26)
		ic.tooltip_text = String(key).capitalize()
		cell.add_child(ic)
		var lbl := UIKit.label("", 15)
		hud_values[key] = lbl
		cell.add_child(lbl)
		hud_row.add_child(cell)
	vbox.add_child(hud)
	holder = Control.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(holder)
	GameState.state_changed.connect(_refresh_hud)
	show_menu()
	if "--ui-smoke" in OS.get_cmdline_user_args():
		_ui_smoke()

## Drives every screen once, headlessly: godot --headless --path . -- --ui-smoke
func _ui_smoke() -> void:
	start_run()
	await get_tree().process_frame
	show_map()
	await get_tree().process_frame
	var target: int = GameState.current_node()["edges"][0]
	begin_travel(target)
	await get_tree().create_timer(8.0).timeout
	show_end(false, "smoke test")
	await get_tree().process_frame
	print("UI SMOKE OK")
	get_tree().quit()

func _refresh_hud() -> void:
	if not GameState.run_active:
		return
	var sick := 0
	for c in GameState.alive_crew():
		if c["sick"]:
			sick += 1
	var crew_txt := "%d" % GameState.alive_crew().size()
	if sick > 0:
		crew_txt += " (%d sick)" % sick
	hud_values["day"].text = str(GameState.day)
	hud_values["fuel"].text = str(GameState.fuel)
	hud_values["rations"].text = str(GameState.food)
	hud_values["hull"].text = "%d/%d" % [GameState.hull, GameState.max_hull]
	hud_values["scrap"].text = str(GameState.scrap)
	hud_values["crew"].text = crew_txt

func _swap(s) -> void:
	if is_instance_valid(current_screen):
		current_screen.queue_free()
	current_screen = s
	s.main = self
	holder.add_child(s)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func show_menu() -> void:
	hud.visible = false
	_swap(MenuScreen.new())

func start_run() -> void:
	GameState.new_game()
	hud.visible = true
	_refresh_hud()
	show_station()

func show_station() -> void:
	_swap(StationScreen.new())

func show_map() -> void:
	_swap(MapScreen.new())

func begin_travel(target_id: int) -> void:
	GameState.fuel = maxi(0, GameState.fuel - GameState.jump_cost())
	GameState.stats["fuel_spent"] += GameState.jump_cost()
	GameState.state_changed.emit()
	var t = TravelScreen.new()
	t.target_id = target_id
	_swap(t)

func arrive(target_id: int) -> void:
	var node := GameState.node_by_id(target_id)
	var pay := 0
	if not node["visited"]:
		pay = 2 + int(GameState.depth() * 4.0)
	node["pay"] = pay
	node["visited"] = true
	GameState.current_node_id = target_id
	GameState.scrap += pay
	GameState.stats["scrap_earned"] += pay
	GameState.stats["waypoints"] += 1
	GameState.state_changed.emit()
	if node["type"] == "end":
		show_end(true, "Against the odds, against the void, you bring your ship into Terminus Gate.")
	else:
		show_station()

func show_end(victory: bool, reason: String) -> void:
	GameState.run_active = false
	var s = EndScreen.new()
	s.victory = victory
	s.reason = reason
	_swap(s)

func settle() -> void:
	var node := GameState.current_node()
	GameState.run_active = false
	var s = EndScreen.new()
	s.victory = false
	s.settled = true
	s.reason = "You sell the ship for parts and take up a quieter life at %s. The Trail goes on without you." % node["name"]
	_swap(s)
