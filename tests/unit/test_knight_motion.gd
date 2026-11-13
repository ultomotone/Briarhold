extends GutTest
## The gnome has weight: he accelerates into a walk, coasts a step after letting go, steps into
## a swing, slides along a stone instead of pushing into it, and does all of it the same way twice.

var tables: ContentTables


func before_all() -> void:
	tables = ContentTables.load_all()


func _world() -> SimWorld:
	var w := SimWorld.new(tables, 11)
	Worldgen.populate(w)
	w.enemies.clear()
	w.knight.vel = Vector3.ZERO
	return w


func _run(w: SimWorld, cmd: Commands, seconds: float) -> void:
	var n: int = int(ceilf(seconds / SimWorld.FIXED_DT))
	for i: int in n:
		w.step(cmd, SimWorld.FIXED_DT)
		cmd.clear_pulses()


func _open_ground(w: SimWorld) -> Vector3:
	# a spot with no obstacle within 12 m, so nothing but the motion rules is being measured
	for r: float in [0.0, 6.0, 12.0, 18.0, 24.0]:
		for a: int in 8:
			var p: Vector3 = w.ground(Vector3(sin(float(a)) * r, 0.0, cos(float(a)) * r))
			if not w.blocked_wide(p, 12.0):
				return p
	return w.knight.pos


func test_walk_ramps_up_not_instantly() -> void:
	var w: SimWorld = _world()
	w.knight.pos = _open_ground(w)
	w.knight.prev = w.knight.pos
	var cmd := Commands.new()
	cmd.move_dir = Vector3(1.0, 0.0, 0.0)
	var top: float = tables.wn("knight", "speed", 5.2) * w.ground_mult(w.knight.pos, "knight")
	_run(w, cmd, 0.03)
	assert_lt(w.knight.vel.length(), top * 0.6, "half a tenth of a second in, he is not at full pace")
	_run(w, cmd, 0.4)
	assert_almost_eq(w.knight.vel.length(), top, 0.05, "and then he is")


func test_release_coasts_a_step_then_stops() -> void:
	var w: SimWorld = _world()
	w.knight.pos = _open_ground(w)
	w.knight.prev = w.knight.pos
	var cmd := Commands.new()
	cmd.move_dir = Vector3(0.0, 0.0, 1.0)
	_run(w, cmd, 1.0)
	var at: Vector3 = w.knight.pos
	cmd.move_dir = Vector3.ZERO
	_run(w, cmd, 0.02)
	assert_gt(w.knight.vel.length(), 1.0, "he does not stop dead on the key coming up")
	_run(w, cmd, 0.5)
	assert_almost_eq(w.knight.vel.length(), 0.0, 0.001)
	var coast: float = SimWorld.flat_dist(at, w.knight.pos)
	assert_gt(coast, 0.1, "a step of follow-through")
	assert_lt(coast, 0.9, "never a slide")


func test_swing_steps_forward_and_slows_him() -> void:
	var w: SimWorld = _world()
	w.knight.pos = _open_ground(w)
	w.knight.prev = w.knight.pos
	w.knight.yaw = 0.0
	var cmd := Commands.new()
	var start: Vector3 = w.knight.pos
	cmd.strike = true
	_run(w, cmd, 0.5)
	var forward: float = (w.knight.pos - start).z
	assert_gt(forward, 0.12, "a lunge into the swing")
	assert_lt(forward, 0.9, "short")


func test_stone_stops_him_and_he_slides() -> void:
	var w: SimWorld = _world()
	var stone: Dictionary = w.obstacles[0]
	var c: Vector3 = stone["pos"]
	var r: float = float(stone["r"])
	w.knight.pos = w.ground(c + Vector3(-(r + 2.0), 0.0, 0.0))
	w.knight.prev = w.knight.pos
	var cmd := Commands.new()
	cmd.move_dir = Vector3(1.0, 0.0, 0.0)
	_run(w, cmd, 3.0)
	assert_false(w.blocked(w.knight.pos, 0.3), "never inside it")
	assert_lt(w.knight.vel.length(), 6.0)
	assert_false(is_nan(w.knight.pos.x) or is_nan(w.knight.vel.x))


func test_motion_is_deterministic() -> void:
	var a: SimWorld = _world()
	var b: SimWorld = _world()
	var cmd_a := Commands.new()
	var cmd_b := Commands.new()
	for i: int in 240:
		var d := Vector3(sin(float(i) * 0.05), 0.0, cos(float(i) * 0.05))
		cmd_a.move_dir = d
		cmd_b.move_dir = d
		cmd_a.strike = i % 50 == 0
		cmd_b.strike = i % 50 == 0
		a.step(cmd_a, SimWorld.FIXED_DT)
		b.step(cmd_b, SimWorld.FIXED_DT)
		cmd_a.clear_pulses()
		cmd_b.clear_pulses()
	assert_eq(a.knight.pos, b.knight.pos)
	assert_eq(a.knight.vel, b.knight.vel)
