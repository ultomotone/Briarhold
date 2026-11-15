## The driver. Owns the one SimWorld, turns Input into Commands, steps the sim at the physics
## rate, and lets the views read it. The only place Input is read; the only place the sim is
## stepped; the only place the wall clock is consulted.
class_name Main
extends Node3D

enum Mode { TITLE, PLAY, PAUSE }

var tables: ContentTables
var pal: PaletteData
var sim: SimWorld
var mode: int = Mode.TITLE
var slot: String = ""
var cmd: Commands = Commands.new()
var cursor: Vector3 = Vector3.INF

var sky: SkyEnv
var terrain: TerrainView
var rig: CameraRig
var knight_view: KnightView
var sprig_view: SprigView
var world_view: WorldView
var fx: FxView
var nav: NavPaths
var hud: Hud
var screen_fx: ScreenFx
var journal: Journal
var _journal_from: int = Mode.PLAY
var title: Title
var pause: Pause
var settings: SettingsStore
var world_root: Node3D
var _elapsed: float = 0.0
var _shot_mode: bool = false
var _shot_whistle: bool = false
var _shot_move: Vector3 = Vector3.ZERO # shot seam: hold this direction, as a key would
var _shot_swing: bool = false # shot seam: keep swinging
var _orbiting: bool = false # middle mouse button held: drag turns and tilts the camera
var _backdrop_t: float = 0.0
var _hit_stop: float = 0.0 # seconds the sim is held after a landed blow: the weight of a hit
var _spread: float = 0.0 # how far the squad has strayed from him (the camera makes room)


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tables = Content.tables
	pal = Palette.data
	settings = SettingsStore.new()
	settings.load_from_disk()
	settings.apply_window()
	sky = SkyEnv.new()
	sky.build(pal)
	add_child(sky)
	rig = CameraRig.new()
	add_child(rig)
	world_root = Node3D.new()
	add_child(world_root)
	screen_fx = ScreenFx.new()
	screen_fx.build()
	screen_fx.visible = false
	add_child(screen_fx)
	hud = Hud.new()
	hud.build(pal, tables)
	add_child(hud)
	pause = Pause.new()
	pause.build(pal, self)
	add_child(pause)
	journal = Journal.new()
	journal.build(pal, self)
	add_child(journal)
	title = Title.new()
	title.build(pal, self)
	add_child(title)
	hud.visible = false
	pause.visible = false
	if not _shot_mode:
		_start_backdrop()
		title.open()


# ---- world lifecycle --------------------------------------------------------------------------

func new_game() -> void:
	var seed: int = int(Time.get_unix_time_from_system()) & 0x7FFFFFFF
	var w := SimWorld.new(tables, seed)
	Worldgen.populate(w)
	slot = _fresh_slot()
	_mount(w)


func continue_game() -> void:
	var slots: Array[Dictionary] = SaveStore.list_slots()
	if slots.is_empty():
		new_game()
		return
	var best: Dictionary = slots[0]
	for s: Dictionary in slots:
		if int(s["saved_at"]) > int(best["saved_at"]):
			best = s
	load_slot(str(best["slot"]))


func load_slot(name: String) -> void:
	var doc: Dictionary = SaveStore.read(name)
	if doc.is_empty():
		new_game()
		return
	var w: SimWorld = Serialize.from_doc(tables, doc)
	slot = name
	var elapsed: float = float(int(Time.get_unix_time_from_system()) - int(Migrate.run(doc)["saved_at"]))
	if elapsed > 30.0:
		HoldSystem.apply_offline(w, elapsed)
	_mount(w)


func save_game(reason: String = "") -> void:
	if sim == null or slot.is_empty():
		return
	var doc: Dictionary = Serialize.to_doc(sim, int(Time.get_unix_time_from_system()))
	var err: Error = SaveStore.write(slot, doc)
	if err != OK:
		push_error("save failed: %d" % err)
	elif not reason.is_empty():
		fx._note("Saved (%s)" % reason)


func quit_to_title() -> void:
	save_game("leaving")
	_unmount()
	mode = Mode.TITLE
	screen_fx.visible = false
	hud.visible = false
	pause.visible = false
	_start_backdrop()
	title.open()


## The home screen's backdrop: the world of his latest save (or a fixed showcase one) standing
## still while the camera drifts round the Hold. Never stepped: it is scenery.
func _start_backdrop() -> void:
	var w: SimWorld = null
	var slots: Array[Dictionary] = SaveStore.list_slots()
	if not slots.is_empty():
		var best: Dictionary = slots[0]
		for s: Dictionary in slots:
			if int(s["saved_at"]) > int(best["saved_at"]):
				best = s
		var doc: Dictionary = SaveStore.read(str(best["slot"]))
		if not doc.is_empty():
			w = Serialize.from_doc(tables, doc)
	if w == null:
		w = SimWorld.new(tables, 7)
		Worldgen.populate(w)
	w.enemies.clear()
	_mount(w)
	slot = ""
	mode = Mode.TITLE
	title.visible = true
	hud.visible = false
	screen_fx.visible = false
	pause.visible = false
	world_view.set_labels_visible(false)
	rig.dist_target = 20.0
	rig.dist = 20.0
	rig.pitch_target = 30.0
	rig.pitch_deg = 30.0
	sim.clock.time = sim.clock.day_seconds * 0.25
	_backdrop_t = 0.0


func _backdrop_follow(delta: float) -> void:
	_backdrop_t += delta
	var ang: float = _backdrop_t * 0.04
	var radius: float = 30.0 + 14.0 * sin(_backdrop_t * 0.023)
	var at: Vector3 = sim.ground(sim.hold.pos + Vector3(cos(ang), 0.0, sin(ang)) * radius)
	rig.yaw_target = -ang + PI * 0.5
	rig.dist_target = 20.0 + 6.0 * sin(_backdrop_t * 0.05)
	rig.pitch_target = 26.0 + 8.0 * sin(_backdrop_t * 0.031)
	rig.follow(at, delta)
	# the light drifts through the day, and the dark is kept short so the land stays in view
	sim.clock.time = fmod(sim.clock.time + delta * 5.0, sim.clock.day_seconds * 0.96)


func _fresh_slot() -> String:
	var used: Dictionary = {}
	for s: Dictionary in SaveStore.list_slots():
		used[str(s["slot"])] = true
	for i: int in range(1, 100):
		var n: String = "hold-%02d" % i
		if not used.has(n):
			return n
	return "hold-99"


func _mount(w: SimWorld) -> void:
	_unmount()
	sim = w
	terrain = TerrainView.new()
	terrain.build(sim.field, pal)
	world_root.add_child(terrain)
	nav = NavPaths.new(get_world_3d().navigation_map)
	sim.paths = nav
	world_view = WorldView.new()
	world_view.build(pal, tables, sim)
	world_root.add_child(world_view)
	sprig_view = SprigView.new()
	sprig_view.build(pal, tables)
	world_root.add_child(sprig_view)
	knight_view = KnightView.new()
	knight_view.build(pal)
	world_root.add_child(knight_view)
	fx = FxView.new()
	fx.build(pal)
	fx.reduced_motion = settings.reduced_motion
	world_root.add_child(fx)
	rig.reduced_motion = settings.reduced_motion
	knight_view.reduced_motion = settings.reduced_motion
	knight_view.on_step = Callable(fx, "dust")
	_hit_stop = 0.0
	rig.trauma = 0.0
	# a fresh view for a fresh game (the home screen's pan leaves the camera low and far)
	rig.yaw_target = 0.0
	rig.yaw = 0.0
	rig.pitch_target = 48.0
	rig.pitch_deg = 48.0
	rig.dist_target = 12.0
	rig.dist = 12.0
	rig.focus = sim.knight.pos
	rig.follow(sim.knight.pos, 1.0)
	sim.nav_dirty = true
	mode = Mode.PLAY
	title.visible = false
	hud.visible = true
	screen_fx.visible = true
	screen_fx.reduced_motion = settings.reduced_motion
	pause.visible = false
	hud.reset()
	fx._note("Day %d. The Hold is yours." % sim.clock.day)


func _unmount() -> void:
	if nav != null:
		nav.dispose()
	for c: Node in world_root.get_children():
		c.queue_free()
	sim = null
	terrain = null
	world_view = null
	sprig_view = null
	knight_view = null
	fx = null
	nav = null


## The Journal holds the world still, like the pause menu; closing it puts things back as they were.
func open_journal(tab: String = "Controls") -> void:
	_journal_from = mode
	if mode == Mode.PLAY:
		mode = Mode.PAUSE
	journal.open(tab)


func close_journal() -> void:
	journal.close()
	if _journal_from == Mode.PLAY and mode == Mode.PAUSE and not pause.visible:
		mode = Mode.PLAY


# ---- input -> commands ----------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.TITLE:
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_J:
		if journal.visible:
			close_journal()
		else:
			open_journal("Controls")
		get_viewport().set_input_as_handled()
		return
	if mode == Mode.PLAY and key != null and key.pressed and not key.echo:
		if key.keycode == KEY_B:
			rig.toggle_behind()
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_CTRL:
			cmd.dodge_pressed = true
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("pause") and journal.visible:
		close_journal()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if mode == Mode.PLAY:
			mode = Mode.PAUSE
			pause.open()
		else:
			mode = Mode.PLAY
			pause.close()
		get_viewport().set_input_as_handled()
		return
	if mode != Mode.PLAY:
		_orbiting = false
		return
	if event.is_action_pressed("strike"):
		cmd.strike = true
	if event.is_action_pressed("walk_here") and cursor != Vector3.INF:
		cmd.walk_target = cursor
	if event.is_action_pressed("throw"):
		cmd.throw_pressed = true
	if event.is_action_pressed("dismiss"):
		cmd.dismiss_pressed = true
	if event.is_action_pressed("charge"):
		cmd.charge_pressed = true
	if event.is_action_pressed("select_prev"):
		cmd.select_delta -= 1
	if event.is_action_pressed("select_next"):
		cmd.select_delta += 1
	if event.is_action_pressed("cam_left"):
		rig.turn(1)
	if event.is_action_pressed("cam_right"):
		rig.turn(-1)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			rig.zoom(-1.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rig.zoom(1.0)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_orbiting = mb.pressed
	elif event is InputEventMouseMotion and _orbiting:
		# the pointer stays visible and free; only the drag distance is read
		var mm: InputEventMouseMotion = event
		rig.orbit(mm.relative)


func _physics_process(delta: float) -> void:
	if mode != Mode.PLAY or sim == null:
		return
	# held inputs, read fresh each tick; pulses were set by _unhandled_input since the last tick
	var f: float = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	var r: float = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var dir: Vector3 = rig.forward() * f + rig.right() * r
	cmd.move_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.ZERO
	if _shot_move != Vector3.ZERO:
		cmd.move_dir = _shot_move
	if _shot_swing and sim.knight.swing_t < 0.0:
		cmd.strike = true
	cmd.whistle_held = Input.is_action_pressed("whistle") or _shot_whistle
	cmd.throw_held = Input.is_action_pressed("throw")
	cmd.swarm_held = Input.is_action_pressed("swarm")
	cmd.pluck_held = Input.is_action_pressed("pluck")
	cmd.store_held = Input.is_action_pressed("store")
	cmd.camp_held = Input.is_action_pressed("camp")
	cmd.cursor = cursor
	if sim.nav_dirty and nav != null:
		nav.bake(sim, terrain.arrays, true)
		sim.nav_dirty = false
	# a landed blow holds the world for a few frames: the sim simply does not step
	if _hit_stop > 0.0:
		_hit_stop -= delta
		return
	sim.step(cmd, delta)
	cmd.clear_pulses()
	for ev: Dictionary in sim.events.drain():
		fx.handle(ev)
		hud.handle(ev)
		_feel(ev)
		if ev["kind"] == "dawn" or ev["kind"] == "night":
			save_game("autosave")


## What a sim event feels like: a thump of the camera, a hold on a landed blow, him rocking back.
func _feel(ev: Dictionary) -> void:
	var kind: String = str(ev["kind"])
	var kpos: Vector3 = sim.knight.pos
	match kind:
		"damage":
			var cause: String = str(ev["cause"])
			var amount: float = float(ev["amount"])
			var target: String = str(ev["target"])
			if target == "knight":
				if amount >= 3.0:
					screen_fx.hurt(clampf(0.3 + amount / 40.0, 0.0, 0.9))
					rig.add_trauma(0.28 + amount / 90.0)
					knight_view.flinch(clampf(amount / 18.0, 0.3, 1.3))
			elif target == "enemy":
				world_view.hit(int(ev["id"]))
				if cause == "Sword":
					rig.add_trauma(0.13)
					_hit_stop = maxf(_hit_stop, 0.05)
				elif cause == "Backstrike":
					rig.add_trauma(0.22)
					_hit_stop = maxf(_hit_stop, 0.08)
				elif cause == "Finisher":
					rig.add_trauma(0.34)
					_hit_stop = maxf(_hit_stop, 0.11)
		"slam", "erupt":
			var d: float = Vector2(ev["pos"].x - kpos.x, ev["pos"].z - kpos.z).length()
			rig.add_trauma(clampf(1.0 - d / 24.0, 0.0, 1.0) * 0.6)
		"enemy_felled":
			var d2: float = Vector2(ev["pos"].x - kpos.x, ev["pos"].z - kpos.z).length()
			rig.add_trauma(clampf(1.0 - d2 / 18.0, 0.0, 1.0) * 0.25)


func _process(delta: float) -> void:
	_elapsed += delta
	if sim == null:
		return
	# while the sim is held for a hit, show exactly where it is: no sliding back and forth
	var alpha: float = Engine.get_physics_interpolation_fraction() if (mode == Mode.PLAY and _hit_stop <= 0.0) else 1.0
	var k: Entities.Knight = sim.knight
	var kp: Vector3 = k.prev.lerp(k.pos, alpha)
	var kvel: Vector3 = k.vel if k.down_t < 0.0 else Vector3.ZERO
	if mode == Mode.TITLE:
		_backdrop_follow(delta)
	if mode == Mode.PLAY:
		# how far the squad has strayed: the camera widens to keep them in frame
		var sum: float = 0.0
		var n: int = 0
		for s: Entities.Sprig in sim.sprigs:
			if s.state == Entities.Sprig.State.FOLLOW:
				sum += SimWorld.flat_dist(s.pos, k.pos)
				n += 1
		_spread = sum / float(n) if n > 0 else 0.0
		rig.track_facing(k.yaw, delta)
		rig.follow(kp, delta, kvel, _spread)
		_update_cursor()
	# tall things cut a window round him (Cutout)
	RenderingServer.global_shader_parameter_set("focus_pos", kp + Vector3(0.0, 0.7, 0.0))
	sky.follow(kp, sim.field.climate(kp.x, kp.z), rig.dist, delta)
	sky.apply(sim.clock.time, sim.clock.day_seconds, sim.clock.night_seconds)
	screen_fx.update(delta, k.hp / maxf(1.0, k.max_hp), SkyEnv.darkness(sim.clock.time, sim.clock.day_seconds, sim.clock.night_seconds))
	var swing: float = -1.0
	if k.swing_t >= 0.0:
		swing = k.swing_t / maxf(0.01, tables.wn("knight", "swing_seconds", 0.44))
	knight_view.dodge_t = k.dodge_t
	knight_view.pose(kp, k.yaw, swing, kvel, k.down_t, delta, _threat_near(k.pos))
	sky.set_weather(sim.weather())
	sprig_view.update(sim, alpha, k.selected_type, delta, _elapsed)
	world_view.update(sim, alpha, _elapsed)
	fx.tick(delta)
	# whistle ring and throw arc follow the cursor
	var whistling: bool = mode == Mode.PLAY and cmd.whistle_held and k.down_t < 0.0
	fx.whistle(SquadSystem.whistle_centre(sim, cmd), SquadSystem.whistle_radius(sim), whistling)
	var can_throw: bool = mode == Mode.PLAY and cursor != Vector3.INF and sim.squad_count(k.selected_type) > 0 and k.down_t < 0.0
	if can_throw:
		var t: Types.SprigType = tables.sprig(k.selected_type)
		var target: Vector3 = sim.ground(Throw.clamp_target(kp, cursor, t.throw_range))
		var total: float = SquadSystem.flight_time(sim, t)
		fx.arc(Throw.arc_points(kp + Vector3(0.0, 1.0, 0.0), target, total, tables.wn("squad", "throw_gravity", 22.0)), true, _lands_on_task(target))
	else:
		fx.arc(PackedVector3Array(), false)
	hud.update(sim, fx.notes(), cursor)


## A beast that means it is close: the sword comes out.
func _threat_near(p: Vector3) -> bool:
	for e: Entities.Enemy in sim.enemies:
		if e.state == Entities.Enemy.State.SLEEP or e.state == Entities.Enemy.State.DEAD or e.state == Entities.Enemy.State.BURROW:
			continue
		var et: Types.EnemyType = sim.enemy_type(e)
		if et.prey:
			continue
		if SimWorld.flat_dist(e.pos, p) < 10.0:
			return true
	return false


## True when a sprig landing at p would have something to do there: an enemy, a load, a closed gate.
func _lands_on_task(p: Vector3) -> bool:
	for e: Entities.Enemy in sim.enemies:
		if e.state != Entities.Enemy.State.DEAD and e.state != Entities.Enemy.State.BURROW and SimWorld.flat_dist(p, e.pos) <= sim.enemy_type(e).radius + 0.6:
			return true
	for o: Entities.WorldObject in sim.objects:
		if not o.taken and SimWorld.flat_dist(p, o.pos) <= o.radius + 0.9:
			return true
	for g: Entities.Gate in sim.gates:
		if not g.open and SimWorld.flat_dist(p, g.pos) <= g.width * 0.5 + 0.8:
			return true
	return false


func _update_cursor() -> void:
	var vp: Viewport = get_viewport()
	var m: Vector2 = vp.get_mouse_position()
	var cam: Camera3D = rig.cam
	var origin: Vector3 = cam.project_ray_origin(m)
	var dir: Vector3 = cam.project_ray_normal(m)
	var hit: Vector3 = sim.field.raycast(origin, dir, 220.0)
	if hit == Vector3.INF or absf(hit.x) > sim.field.bound or absf(hit.z) > sim.field.bound:
		cursor = Vector3.INF
	else:
		cursor = hit


# ---- the screenshot seam ------------------------------------------------------------------------

## Boot straight into a fixture world, no title, for tools/shot.gd.
func boot_for_shot(fixture_path: String) -> void:
	_shot_mode = true
	title.visible = false
	var text: String = FileAccess.get_file_as_string(fixture_path)
	var v: Variant = JSON.parse_string(text)
	var w: SimWorld
	if v is Dictionary:
		w = Serialize.from_doc(tables, v)
	else:
		w = SimWorld.new(tables, 7)
		Worldgen.populate(w)
	slot = ""
	_mount(w)
	# a squad at his heels so the shot shows the game, not an empty clearing
	for i: int in 14:
		var ang: float = float(i) / 14.0 * TAU
		w.spawn_sprig("ember" if i % 3 != 0 else "stone", w.knight.pos + Vector3(sin(ang), 0.0, cos(ang)) * 1.6, Entities.Sprig.State.FOLLOW, i % 3)
	cursor = w.ground(w.knight.pos + Vector3(4.0, 0.0, -3.0))


## Deterministic poses for the shot harness: "throw" arcs one sprig; "night" jumps to dusk.
func shot_pose(name: String) -> void:
	match name:
		"throw":
			cmd.throw_pressed = true
		"night":
			sim.clock.time = sim.clock.day_seconds + 10.0
		"whistle":
			_shot_whistle = true
		"village":
			_shot_village()
		"hills":
			_shot_hills()
		"journal":
			open_journal("Bounties")
		"journal_close":
			close_journal()
		"run":
			_shot_run()
		"swing":
			_shot_swing_at_beast()
		"bestiary":
			_shot_bestiary()
		"arctic":
			_shot_climate(0)
		"desert":
			_shot_climate(1)
		"jungle":
			_shot_climate(2)
		"forest":
			_shot_forest()
		"boss":
			_shot_boss()
		"far":
			_shot_far()
		_:
			if name.begins_with("region:"):
				_shot_whistle = false
				_shot_to_region(name.substr(7))


## Shot seam: below the highest ground in the field, looking up at it from a long way back.
func _shot_hills() -> void:
	_shot_move = Vector3.ZERO
	_shot_swing = false
	sim.enemies.clear()
	var best := Vector3.ZERO
	var best_h: float = -99.0
	var b: float = sim.field.bound - 20.0
	var x: float = -b
	while x <= b:
		var z: float = -b
		while z <= b:
			var hh: float = sim.field.height_at(x, z)
			if hh > best_h and not sim.blocked_wide(Vector3(x, 0.0, z), 3.0):
				best_h = hh
				best = Vector3(x, 0.0, z)
			z += 10.0
		x += 10.0
	var away: Vector3 = (sim.hold.pos - best)
	away.y = 0.0
	away = away.normalized()
	_shot_stand(best + away * 45.0, atan2(-away.x, -away.z), 34.0)
	rig.pitch_target = 24.0
	rig.pitch_deg = 24.0
	print("HILLS highest %.1f m" % best_h)


## Shot seam: a Hold with four posts up, a fifth half-built, bundles lying about, the hearth fed.
func _shot_village() -> void:
	_shot_move = Vector3.ZERO
	_shot_swing = false
	_shot_whistle = false
	sim.enemies.clear()
	for i: int in 13:
		var o: Entities.WorldObject = sim.spawn_object("stalk_bundle", sim.hold.pos)
		CarrySystem._finish(sim, o)
	sim.village.fuel = Village.FUEL_MAX
	sim.spawn_object("stalk_bundle", sim.hold.pos + Vector3(3.0, 0.0, 7.0))
	sim.spawn_object("stalk_bundle", sim.hold.pos + Vector3(5.0, 0.0, 6.0))
	_shot_stand(sim.hold.pos + Vector3(0.0, 0.0, 4.0), PI, 16.0)
	sim.clock.time = sim.clock.day_seconds - 60.0


## Shot seam: he runs across open ground with the squad strung out behind him.
func _shot_run() -> void:
	_shot_whistle = false
	_shot_swing = false
	sim.enemies.clear()
	_shot_stand(Vector3(-14.0, 0.0, 12.0), PI * 0.25, 11.0)
	_shot_move = Vector3(sin(PI * 0.25), 0.0, cos(PI * 0.25))
	rig.pitch_target = 46.0
	rig.pitch_deg = 46.0


## Shot seam: mid-swing at a beetle in front of him, the blow landing.
func _shot_swing_at_beast() -> void:
	_shot_move = Vector3.ZERO
	var at: Vector3 = sim.knight.pos
	var yaw: float = sim.knight.yaw
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	sim.enemies.clear()
	var e: Entities.Enemy = sim.spawn_enemy("field_beetle", sim.ground(at + fwd * 1.5))
	e.state = Entities.Enemy.State.IDLE
	e.yaw = yaw + PI
	e.hp = 99999.0
	e.max_hp = 99999.0
	_shot_swing = true
	rig.dist_target = 8.0
	rig.dist = 8.0


## Shot seam: one of each beast in a row in front of him, asleep or idle, the mole underground.
func _shot_bestiary() -> void:
	_shot_whistle = false
	var at: Vector3 = sim.ground(Vector3(0.0, 0.0, 30.0))
	sim.knight.pos = at
	sim.knight.prev = at
	sim.enemies.clear()
	for s: Entities.Sprig in sim.sprigs:
		if s.state == Entities.Sprig.State.FOLLOW:
			s.pos = sim.ground(at + Vector3(float(s.id % 5) * 0.4 - 0.8, 0.0, 1.2 + float(s.id % 3) * 0.4))
			s.prev = s.pos
			s.smooth_target = s.pos
	sim.anchor = Vector3.INF
	var kinds: PackedStringArray = ["cinder_hog", "pounce_toad", "shellback", "gale_puff", "mire_hog", "hollow_mole"]
	for i: int in kinds.size():
		var p: Vector3 = sim.push_out(at + Vector3(-7.5 + 3.0 * float(i), 0.0, -6.0 - 1.5 * float(i % 2)), 1.0)
		var e: Entities.Enemy = sim.spawn_enemy(kinds[i], p)
		e.state = Entities.Enemy.State.SLEEP if kinds[i] != "hollow_mole" else Entities.Enemy.State.BURROW
		e.yaw = PI * 0.15 * float(i - 3) + PI
		e.surface_t = 99.0
	rig.focus = at
	rig.yaw_target = 0.0
	rig.yaw = 0.0
	rig.dist_target = 15.0
	rig.dist = 15.0
	cursor = sim.ground(at + Vector3(0.0, 0.0, -6.0))


## Shot seam helpers: stand him (and his squad) at p facing yaw, camera behind at dist.
func _shot_stand(p: Vector3, yaw: float, dist: float) -> void:
	_shot_whistle = false
	var at: Vector3 = sim.ground(p)
	sim.knight.pos = at
	sim.knight.prev = at
	sim.knight.yaw = yaw
	for s: Entities.Sprig in sim.sprigs:
		if s.state == Entities.Sprig.State.FOLLOW:
			s.pos = sim.ground(at + Vector3(float(s.id % 5) * 0.45 - 0.9, 0.0, 0.0) - Vector3(sin(yaw), 0.0, cos(yaw)) * (1.2 + float(s.id % 3) * 0.4))
			s.prev = s.pos
			s.smooth_target = s.pos
	sim.anchor = Vector3.INF
	rig.focus = at
	rig.yaw_target = yaw + PI
	rig.yaw = rig.yaw_target
	rig.dist_target = dist
	rig.dist = dist
	sky.climate_here = sim.field.climate(at.x, at.z)
	cursor = sim.ground(at + Vector3(sin(yaw), 0.0, cos(yaw)) * 5.0)


## Shot seam: the nearest open ground deep in a far climate (0 arctic, 1 desert, 2 jungle).
func _shot_climate(idx: int) -> void:
	var best := Vector3.INF
	var best_d: float = 1e9
	var b: float = sim.field.bound - 10.0
	var step: float = 8.0
	var x: float = -b
	while x <= b:
		var z: float = -b
		while z <= b:
			var cl: Vector3 = sim.field.climate(x, z)
			var d: float = x * x + z * z
			if cl[idx] > 0.85 and d < best_d and not sim.blocked_wide(Vector3(x, 0.0, z), 3.0):
				best = Vector3(x, 0.0, z)
				best_d = d
			z += step
		x += step
	if best == Vector3.INF:
		return
	sim.enemies.clear()
	_shot_stand(best, atan2(-best.x, -best.z) + PI, 16.0)


## Shot seam: at the mouth of a hollow log, looking down it.
func _shot_forest() -> void:
	for sc: Dictionary in sim.scenery:
		if sc["kind"] != "hollow":
			continue
		var a: Vector3 = sc["a"]
		var b: Vector3 = sc["b"]
		var dir: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
		sim.enemies.clear()
		_shot_stand(a - dir * 4.0, atan2(dir.x, dir.z), 14.0)
		return


## Shot seam: at the edge of a boss arena with the boss awake and coming.
func _shot_boss() -> void:
	for ar: Dictionary in sim.arenas:
		if str(ar["boss"]) != "thornback_behemoth":
			continue
		var c: Vector3 = ar["pos"]
		var toward: Vector3 = (Vector3.ZERO - c)
		toward.y = 0.0
		toward = toward.normalized()
		# the earlier shots cleared the field: a fresh boss, awake at the centre, facing him, a
		# moment before it decides what to do
		sim.enemies.clear()
		var e: Entities.Enemy = sim.spawn_enemy("thornback_behemoth", c)
		e.state = Entities.Enemy.State.IDLE
		e.yaw = atan2(toward.x, toward.z)
		e.cooldown = 5.0
		_shot_stand(c + toward * 10.0, atan2(-toward.x, -toward.z), 22.0)
		return


func w_is_boss(e: Entities.Enemy) -> bool:
	var et: Types.EnemyType = sim.enemy_type(e)
	return et != null and et.boss


## Shot seam: zoomed far out over a ruin, to see the lie of the land.
func _shot_far() -> void:
	var at: Vector3 = sim.knight.pos
	for sc: Dictionary in sim.scenery:
		if sc["kind"] == "column":
			at = sim.ground(sc["pos"] + Vector3(4.0, 0.0, 6.0))
			break
	sim.knight.pos = at
	sim.knight.prev = at
	sim.enemies.clear()
	rig.focus = at
	rig.dist_target = CameraRig.DIST_MAX
	rig.dist = CameraRig.DIST_MAX
	rig.pitch_target = 40.0
	rig.pitch_deg = 40.0


## Shot seam: stand him on the Hold side of a territory with the squad around him.
func _shot_to_region(id: String) -> void:
	for r: Dictionary in sim.regions:
		if r["id"] != id:
			continue
		var c: Vector3 = r["pos"]
		var toward: Vector3 = (sim.hold.pos - c)
		toward.y = 0.0
		toward = toward.normalized()
		var at: Vector3 = sim.ground(c + toward * 4.0)
		sim.knight.pos = at
		sim.knight.prev = at
		sim.knight.yaw = atan2(-toward.x, -toward.z)
		for s: Entities.Sprig in sim.sprigs:
			if s.state == Entities.Sprig.State.FOLLOW:
				s.pos = sim.ground(at + toward * 1.5 + Vector3(float(s.id % 5) * 0.4 - 0.8, 0.0, float(s.id % 3) * 0.4))
				s.prev = s.pos
				s.smooth_target = s.pos
		sim.anchor = Vector3.INF
		rig.focus = at
		rig.yaw_target = atan2(toward.x, toward.z)
		rig.yaw = rig.yaw_target
		cursor = sim.ground(c)
		return
