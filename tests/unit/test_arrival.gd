extends GutTest
## S002: followers slow into their slots, and sprigs at rest glance about on their own phases.

var tables: ContentTables


func before_all() -> void:
	tables = ContentTables.load_all()


func _clear_world() -> SimWorld:
	var w := SimWorld.new(tables, 5)
	Worldgen.populate(w)
	w.enemies.clear()
	w.obstacles.clear()
	w.gates.clear()
	w._ob_grid_n = -1
	return w


func test_follower_slows_into_its_slot_and_settles() -> void:
	var w := _clear_world()
	var o := Vector3(40.0, 0.0, 40.0)
	w.knight.pos = w.ground(o)
	w.knight.prev = w.knight.pos
	var s: Entities.Sprig = w.spawn_sprig("ember", w.ground(o + Vector3(0.0, 0.0, -6.0)), Entities.Sprig.State.FOLLOW, 0)
	var cmd := Commands.new()
	var ps: Array[Vector3] = []
	for i: int in 60 * 20:
		w.step(cmd, SimWorld.FIXED_DT)
		cmd.clear_pulses()
		ps.append(s.pos)
	var home: Vector3 = s.pos
	var far_peak: float = 0.0
	var near_peak: float = 0.0
	for i: int in range(1, ps.size()):
		var gap: float = SimWorld.flat_dist(ps[i], home)
		var v: float = SimWorld.flat_dist(ps[i], ps[i - 1]) / SimWorld.FIXED_DT
		if gap > 2.0:
			far_peak = maxf(far_peak, v)
		elif gap < 0.5 and gap > 0.1:
			near_peak = maxf(near_peak, v)
	assert_gt(far_peak, 0.5, "it did walk")
	assert_lt(near_peak, far_peak * 0.6, "and slowed for the last stretch")
	assert_lt(SimWorld.flat_dist(ps[ps.size() - 1], ps[ps.size() - 60]), 0.05, "and then stood still")


func test_glance_is_bounded_rare_and_per_sprig() -> void:
	var w := _clear_world()
	var a: Entities.Sprig = w.spawn_sprig("ember", w.ground(Vector3(40, 0, 40)), Entities.Sprig.State.IDLE, 0)
	var b: Entities.Sprig = w.spawn_sprig("ember", w.ground(Vector3(42, 0, 40)), Entities.Sprig.State.IDLE, 0)
	a.phase = 0.0
	b.phase = 3.0
	var zero: int = 0
	var differ: int = 0
	var peak: float = 0.0
	var cmd := Commands.new()
	for i: int in 60 * 30:
		w.step(cmd, SimWorld.FIXED_DT)
		var ga: float = SquadSystem.glance(w, a)
		var gb: float = SquadSystem.glance(w, b)
		peak = maxf(peak, absf(ga))
		if ga == 0.0:
			zero += 1
		if not is_equal_approx(ga, gb):
			differ += 1
	assert_gt(peak, 0.5, "it does look about")
	assert_lt(peak, 1.0, "never far")
	assert_gt(zero, 60 * 30 / 2, "mostly it just stands")
	assert_gt(differ, 60, "and two sprigs do not glance in step")


func test_glance_never_jumps() -> void:
	var w := _clear_world()
	var a: Entities.Sprig = w.spawn_sprig("ember", w.ground(Vector3(40, 0, 40)), Entities.Sprig.State.IDLE, 0)
	a.phase = 0.7
	var cmd := Commands.new()
	w.step(cmd, SimWorld.FIXED_DT)
	var last: float = SquadSystem.glance(w, a)
	for i: int in 60 * 30:
		w.step(cmd, SimWorld.FIXED_DT)
		var g: float = SquadSystem.glance(w, a)
		assert_lt(absf(g - last), 0.2, "a glance eases, it never snaps (tick %d)" % w.tick)
		last = g
