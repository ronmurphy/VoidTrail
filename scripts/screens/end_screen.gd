extends Control
## Run over — victory or death, stats, and the option to ride again.

var main
var victory := false
var settled := false
var reason := ""

func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var head_text := "LOST TO THE VOID"
	var head_color := UIKit.BAD
	if victory:
		head_text = "THE CROSSING IS MADE"
		head_color = UIKit.GOOD
	elif settled:
		head_text = "THE TRAIL ENDS HERE"
		head_color = UIKit.WARN
	var head := UIKit.title(head_text, 40)
	head.add_theme_color_override("font_color", head_color)
	box.add_child(head)
	var r := UIKit.wrap_label(reason, 17)
	r.custom_minimum_size = Vector2(560, 0)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(r)
	var crew_word := "at the end"
	if victory:
		crew_word = "stepping off the ramp"
	elif settled:
		crew_word = "starting a new life"
	var stats := UIKit.label("%d days on the Trail   —   %d crew %s   —   %d scrap in the hold" % [
		GameState.day, GameState.alive_crew().size(), crew_word, GameState.scrap], 15, UIKit.DIM)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(stats)
	box.add_child(_build_report())
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	box.add_child(spacer)
	var again := UIKit.button("Ride the Trail Again", 18)
	again.pressed.connect(func(): main.start_run())
	box.add_child(again)
	var menu := UIKit.button("Main Menu", 15)
	menu.pressed.connect(func(): main.show_menu())
	box.add_child(menu)

func _build_report() -> PanelContainer:
	var st: Dictionary = GameState.stats
	var dead := 0
	for c in GameState.crew:
		if c["dead"]:
			dead += 1
	var joined: int = maxi(0, GameState.crew.size() - 4)
	var panel := UIKit.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)
	vb.add_child(UIKit.label("RUN REPORT", 13, UIKit.DIM))
	var lines := [
		"Waypoints reached: %d      Encounters: %d      Crew incidents: %d" % [st["waypoints"], st["encounters"], st["incidents"]],
		"Fights won: %d      Fights lost: %d" % [st["fights_won"], st["fights_lost"]],
		"Rations eaten: %d      Fuel spent: %d      Hull damage taken: %d" % [st["rations_eaten"], st["fuel_spent"], st["hull_damage"]],
		"Scrap earned: %d      Scrap spent: %d" % [st["scrap_earned"], st["scrap_spent"]],
		"Crew lost: %d      Crew gained: %d" % [dead, joined],
	]
	for l in lines:
		vb.add_child(UIKit.label(l, 14))
	return panel
