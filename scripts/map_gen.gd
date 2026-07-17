class_name MapGen
## Generates the run map: a layered graph of waypoints from Harbor's End to Terminus Gate.

const COLS := 8
## Abstract map-space dimensions; screens scale these to fit.
const COL_SPACING := 140.0
const FIELD_W := COL_SPACING * (COLS - 1)
const FIELD_H := 400.0
const MID_TYPES := ["planet", "station", "colony", "depot"]
const NAME_A := ["Kep", "Vor", "Tau", "Ere", "Nyx", "Hal", "Ost", "Mira", "Zel", "Cor", "Ash", "Bren"]
const NAME_B := ["ler", "gana", "ris", "bus", "moor", "cyon", "dara", "th", "on", "ova", "min", "dor"]

static func generate(rng: RandomNumberGenerator) -> Dictionary:
	var nodes := []
	var columns := []
	nodes.append(_make_node(rng, 0, 0, 0.5, "start", "Harbor's End"))
	columns.append([0])
	var next_id := 1
	for col in range(1, COLS - 1):
		var count := rng.randi_range(2, 3)
		var ids := []
		for i in count:
			var row := (float(i) + 0.3 + rng.randf() * 0.4) / float(count)
			var type: String = MID_TYPES[rng.randi_range(0, MID_TYPES.size() - 1)]
			nodes.append(_make_node(rng, next_id, col, row, type, _node_name(rng)))
			ids.append(next_id)
			next_id += 1
		columns.append(ids)
	nodes.append(_make_node(rng, next_id, COLS - 1, 0.5, "end", "Terminus Gate"))
	columns.append([next_id])
	for col in COLS - 1:
		var cur: Array = columns[col]
		var nxt: Array = columns[col + 1]
		for id in cur:
			var tgt: int = nxt[rng.randi_range(0, nxt.size() - 1)]
			nodes[id]["edges"].append(tgt)
		for nid in nxt:
			var has_in := false
			for id in cur:
				if nid in nodes[id]["edges"]:
					has_in = true
			if not has_in:
				var from: int = cur[rng.randi_range(0, cur.size() - 1)]
				nodes[from]["edges"].append(nid)
		for id in cur:
			if rng.randf() < 0.45:
				var extra: int = nxt[rng.randi_range(0, nxt.size() - 1)]
				if not extra in nodes[id]["edges"]:
					nodes[id]["edges"].append(extra)
	return {"nodes": nodes, "cols": COLS}

static func _make_node(rng: RandomNumberGenerator, id: int, col: int, row: float, type: String, node_name: String) -> Dictionary:
	var jx := 0.0
	if col > 0 and col < COLS - 1:
		jx = rng.randf_range(-20.0, 20.0)
	var pos := Vector2(col * COL_SPACING + jx, row * FIELD_H)
	# Fixed per-node bias so travel estimates are fuzzy but stable within a run.
	var est_bias := rng.randi_range(-2, 2)
	return {"id": id, "col": col, "row": row, "type": type, "name": node_name,
		"pos": pos, "est_bias": est_bias, "edges": [], "visited": false}

static func _node_name(rng: RandomNumberGenerator) -> String:
	var n: String = NAME_A[rng.randi_range(0, NAME_A.size() - 1)] + NAME_B[rng.randi_range(0, NAME_B.size() - 1)]
	if rng.randf() < 0.4:
		n += "-%d" % rng.randi_range(2, 9)
	return n
