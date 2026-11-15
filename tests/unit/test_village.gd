extends GutTest
## The village: three stalk bundles raise a post, a fed hearth widens the safe ring, stalkers chew
## posts down, and all of it survives a save.

var tables: ContentTables


func before_all() -> void:
	tables = ContentTables.load_all()


func _world() -> SimWorld:
	var w := SimWorld.new(tables, 9)
	Worldgen.populate(w)
	w.enemies.clear()
	w.step(Commands.new(), SimWorld.FIXED_DT) # sites appear on the first tick
	return w


func _bundle(w: SimWorld) -> Entities.WorldObject:
	return w.spawn_object("stalk_bundle", w.hold.pos + Vector3(2.0, 0.0, 0.0))


func test_sites_ring_the_hold() -> void:
	var w := _world()
	assert_eq(w.village.posts.size(), Village.SITES)
	for p: Dictionary in w.village.posts:
		assert_lt(SimWorld.flat_dist(p["pos"], w.hold.pos), w.hold.safe_radius)


func test_three_bundles_raise_a_post() -> void:
	var w := _world()
	var before: int = w.obstacles.size()
	for i: int in 3:
		CarrySystem._finish(w, _bundle(w))
	assert_eq(w.village.built_count(), 1)
	assert_eq(w.obstacles.size(), before + 1)


func test_full_ring_then_the_hearth() -> void:
	var w := _world()
	for i: int in Village.SITES * Village.GOAL:
		CarrySystem._finish(w, _bundle(w))
	assert_eq(w.village.built_count(), Village.SITES)
	assert_eq(w.village.fuel, 0.0)
	CarrySystem._finish(w, _bundle(w))
	assert_gt(w.village.fuel, 0.0, "with every post up, a bundle is kindling")


func test_fed_hearth_widens_the_safe_ring() -> void:
	var w := _world()
	w.village.fuel = Village.FUEL_MAX
	w.step(Commands.new(), SimWorld.FIXED_DT)
	assert_gt(w.hold.safe_bonus, 1.0)
	var edge: Vector3 = w.hold.pos + Vector3(w.hold.safe_radius + 1.0, 0.0, 0.0)
	assert_true(w.hold.in_safe(edge))


func test_hearth_burns_down_at_night_only() -> void:
	var w := _world()
	w.village.fuel = 100.0
	w.clock.time = 10.0
	for i: int in 120:
		w.step(Commands.new(), SimWorld.FIXED_DT)
	assert_almost_eq(w.village.fuel, 100.0, 0.001, "by day it holds")
	w.clock.time = w.clock.day_seconds + 5.0
	for i: int in 120:
		w.step(Commands.new(), SimWorld.FIXED_DT)
	assert_lt(w.village.fuel, 99.0)


func test_stalker_chews_a_post_down() -> void:
	var w := _world()
	for i: int in 3:
		CarrySystem._finish(w, _bundle(w))
	var post: Dictionary = {}
	for p: Dictionary in w.village.posts:
		if bool(p["built"]):
			post = p
	var e: Entities.Enemy = w.spawn_enemy("night_stalker", post["pos"])
	e.state = Entities.Enemy.State.IDLE
	for i: int in 60 * 12:
		VillageSystem.chew(w, e, SimWorld.FIXED_DT)
	assert_false(bool(post["built"]), "chewed through")
	assert_eq(w.village.posts_lost_tonight, 1)
	assert_false(w.blocked(post["pos"], 0.1), "and nothing stands there")


func test_village_survives_a_save() -> void:
	var w := _world()
	for i: int in 3:
		CarrySystem._finish(w, _bundle(w))
	CarrySystem._finish(w, _bundle(w))
	w.village.fuel = 77.0
	var doc: Dictionary = Serialize.to_doc(w, 1)
	var back: SimWorld = Serialize.from_doc(tables, doc)
	assert_eq(back.village.built_count(), 1)
	assert_eq(back.village.posts.size(), w.village.posts.size())
	assert_almost_eq(back.village.fuel, 77.0, 0.11)


func test_golden_v4_fixture_loads() -> void:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save-v4.json"))
	var w: SimWorld = Serialize.from_doc(tables, v)
	assert_eq(w.village.posts.size(), 2)
	assert_eq(w.village.built_count(), 1)
	assert_almost_eq(w.village.fuel, 120.0, 0.001)


func test_v3_save_migrates_to_an_empty_village() -> void:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save-v3.json"))
	var m: Dictionary = Migrate.run(v)
	assert_eq(int(m["schemaVersion"]), Migrate.CURRENT)
	assert_eq((m["village"]["posts"] as Array).size(), 0)
