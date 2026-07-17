# Voidtrail

An Oregon Trail–style roguelite in space, built with Godot 4 for the web.

One ship, one crossing: guide your hauler and crew across a procedurally
generated chain of waypoints from **Harbor's End** to **Terminus Gate**.
Travel is the dangerous part — random encounters fire *between* waypoints,
and they come more often and hit harder the deeper you get. Making dock is
the reward: trade, repair, treat your crew, and outfit the ship before the
next leg.

## Core loop

1. **Star map** — pick the next waypoint (branching node graph, FTL-style).
2. **Travel leg** — days tick by, rations drain, encounters interrupt with
   choices whose odds depend on your ship modules.
3. **Dock** — spend scrap on fuel, rations, repairs, medbay, and module
   upgrades. Each waypoint type has one cheap deal (planets: food,
   depots: fuel, colonies: repairs, stations: modules).
4. Reach Terminus Gate or die trying. Death is permanent; every map is new.

## Systems

- **Resources**: fuel (jumps), rations (crew eat 1 per 2 crew per day;
  starvation drains health), hull (0 = death), scrap (currency).
- **Distance matters**: waypoints have real map positions; farther targets
  take more days. The map tooltip estimates days/rations per trip — the
  estimate has a fixed per-waypoint bias, and better scanners see through it.
- **Crew**: individually named, can get hurt, sick, or die. All dead = run over.
- **Ship modules**: 4 slots (engine / weapon / scanner / plating), 3 tiers each.
  Tiers shift encounter odds, jump costs, encounter frequency, and max hull.
- **Difficulty**: encounter chance and damage scale with map depth.

## Run it

Open the project in Godot 4.x and press F5, or from the CLI:

```sh
godot --path .
```

Headless smoke test (map connectivity, all encounter branches, 60 simulated runs):

```sh
godot --headless --path . -s tests/smoke.gd
```

## Layout

- `scripts/game_state.gd` — autoload: resources, crew, modules, map state
- `scripts/map_gen.gd` — procedural waypoint graph
- `scripts/encounters.gd` — encounter data + resolution (depth-scaled)
- `scripts/module_catalog.gd` — ship equipment definitions
- `scripts/screens/` — menu, star map, travel, station, end screens (code-built UI)
