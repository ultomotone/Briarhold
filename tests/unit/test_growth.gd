extends GutTest
## Growth: the gnome levels by doing and spends points; sprigs have fixed traits with small edges;
## the camp has a level; all of it survives a save (golden v5 fixture).

var tables: ContentTables


func before_all() -> void:
	tables = ContentTables.load_all()


func _world() -> SimWorld:
	var w := SimWorld.new(tables, 4)
	Worldgen.populate(w)
	w.enemies.clear()
	return w


func test_xp_levels_the_gnome_and_gives_a_point() -> void:
	var w := _world()
	KnightSystem.grant_xp(w, KnightSystem.xp_needed(1))
	assert_eq(w.knight.level, 2)
	assert_eq(w.knight.points, 1)


func test_perks_change_the_numbers_and_cap_at_ten() -> void:
	var w := _world()
	w.knight.points = 12
	for i: int in 12:
		KnightSystem.spend(w, "vigor")
	assert_eq(int(w.knight.perks["vigor"]), 10)
	assert_eq(w.knight.points, 2, "twelve points, ten spent")
	assert_almost_eq(w.knight.max_hp, tables.wn("knight", "hp", 100.0) + 100.0, 0.01)
	assert_false(KnightSystem.spend(w, "nonsense"))


func test_every_sprig_has_a_trait_and_it_is_fixed_by_the_seed() -> void:
	var a := _world()
	var b := _world()
	var sa: Entities.Sprig = a.spawn_sprig("ember", Vector3(3, 0, 3), Entities.Sprig.State.IDLE)
	var sb: Entities.Sprig = b.spawn_sprig("ember", Vector3(3, 0, 3), Entities.Sprig.State.IDLE)
	assert_true(Traits.IDS.has(sa.trait_id))
	assert_eq(sa.trait_id, sb.trait_id)


func test_sturdy_survives_exactly_one_deadly_blow() -> void:
	var w := _world()
	var s: Entities.Sprig = w.spawn_sprig("ember", Vector3(3, 0, 3), Entities.Sprig.State.IDLE)
	s.trait_id = "sturdy"
	w.kill_sprig(s, "test")
	assert_ne(s.state, Entities.Sprig.State.DEAD)
	w.kill_sprig(s, "test")
	assert_eq(s.state, Entities.Sprig.State.DEAD)


func test_camp_level_rises_with_posts_and_hearth() -> void:
	var v := Village.new()
	assert_eq(v.level(), 1)
	for i: int in 6:
		v.posts.append({"pos": Vector3.ZERO, "progress": 3, "built": true, "hp": 60.0, "ob": -1})
	assert_eq(v.level(), 3)
	v.fuel = Village.FUEL_MAX
	assert_eq(v.level(), 4)


func test_idle_sprig_in_the_ring_fetches_a_bundle() -> void:
	var w := _world()
	w.step(Commands.new(), SimWorld.FIXED_DT)
	var b: Entities.WorldObject = w.spawn_object("stalk_bundle", w.hold.pos + Vector3(6.0, 0.0, 0.0))
	var s: Entities.Sprig = w.spawn_sprig("ember", w.hold.pos + Vector3(-2.0, 0.0, 0.0), Entities.Sprig.State.IDLE)
	s.idle_scan = 0
	for i: int in 120:
		w.step(Commands.new(), SimWorld.FIXED_DT)
	assert_true(b.carriers.has(s.id) or s.state == Entities.Sprig.State.CARRY, "it took up the bundle on its own")


func test_golden_v5_fixture_loads() -> void:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save-v5.json"))
	var w: SimWorld = Serialize.from_doc(tables, v)
	assert_eq(w.knight.level, 3)
	assert_eq(w.knight.points, 2)
	assert_eq(int(w.knight.perks["stride"]), 2)
	assert_almost_eq(w.knight.max_hp, tables.wn("knight", "hp", 100.0) + 10.0, 0.01)
	for s: Entities.Sprig in w.sprigs:
		assert_eq(s.trait_id, "keen")


func test_growth_survives_a_save() -> void:
	var w := _world()
	w.knight.level = 5
	w.knight.points = 3
	w.knight.perks["edge"] = 4
	var back: SimWorld = Serialize.from_doc(tables, Serialize.to_doc(w, 1))
	assert_eq(back.knight.level, 5)
	assert_eq(int(back.knight.perks["edge"]), 4)


func test_sprigs_level_by_working_and_it_saves() -> void:
	var w := _world()
	var s: Entities.Sprig = w.spawn_sprig("ember", Vector3(3, 0, 3), Entities.Sprig.State.IDLE)
	s.trait_id = ""
	assert_eq(Traits.level(s), 1)
	var base: float = Traits.damage_mult(s)
	Traits.earn(w, s, Traits.XP_PER_LEVEL * 3)
	assert_eq(Traits.level(s), 4)
	assert_gt(Traits.damage_mult(s), base)
	Traits.earn(w, s, 9999)
	assert_eq(Traits.level(s), Traits.MAX_LEVEL)
	var back: SimWorld = Serialize.from_doc(tables, Serialize.to_doc(w, 1))
	var found: bool = false
	for b: Entities.Sprig in back.sprigs:
		if b.xp >= 9999:
			found = true
	assert_true(found)


func test_every_type_has_a_plain_role_line() -> void:
	for id: String in tables.sprig_order:
		assert_false(tables.sprig(id).role().is_empty())
