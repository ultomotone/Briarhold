extends GutTest
## A follower boxed into a cup of stones, with the gnome beyond its back wall, finds the mouth.

var tables: ContentTables


func before_all() -> void:
	tables = ContentTables.load_all()


func test_follower_leaves_a_cup() -> void:
	var w := SimWorld.new(tables, 5)
	Worldgen.populate(w)
	w.enemies.clear()
	w.obstacles.clear()
	w.gates.clear()
	w._ob_grid_n = -1
	var o := Vector3(40.0, 0.0, 40.0)
	# a cup: back wall at z=+2, side walls at x=-2 and x=+2, open toward -z
	for i: int in range(-4, 5):
		w.obstacles.append({"pos": w.ground(o + Vector3(float(i) * 0.5, 0.0, 2.0)), "r": 0.42, "h": 1.0, "kind": "stone"})
	for j: int in range(-4, 3):
		w.obstacles.append({"pos": w.ground(o + Vector3(-2.0, 0.0, float(j) * 0.5)), "r": 0.42, "h": 1.0, "kind": "stone"})
		w.obstacles.append({"pos": w.ground(o + Vector3(2.0, 0.0, float(j) * 0.5)), "r": 0.42, "h": 1.0, "kind": "stone"})
	var s: Entities.Sprig = w.spawn_sprig("ember", w.ground(o + Vector3(0.0, 0.0, 0.6)), Entities.Sprig.State.FOLLOW, 0)
	w.knight.pos = w.ground(o + Vector3(0.0, 0.0, 9.0))
	w.knight.prev = w.knight.pos
	var cmd := Commands.new()
	for i: int in 60 * 40:
		w.step(cmd, SimWorld.FIXED_DT)
		cmd.clear_pulses()
	assert_lt(SimWorld.flat_dist(s.pos, w.knight.pos), 6.0, "it got out and came to him")
