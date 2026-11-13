## The knight: movement, the sword, regen, and going down. He fights free of the squad.
class_name KnightSystem
extends RefCounted


static func step(w: SimWorld, cmd: Commands, dt: float) -> void:
	var k: Entities.Knight = w.knight
	var c: ContentTables = w.content
	if k.down_t >= 0.0:
		k.down_t += dt
		k.vel = Vector3.ZERO
		if k.down_t >= 2.2:
			k.down_t = -1.0
			k.hp = k.max_hp
			k.pos = w.ground(w.hold.pos + Vector3(0.0, 0.0, 2.5))
			k.prev = k.pos
			k.walk_target = Vector3.INF
			w.events.push("knight_up", {"pos": k.pos})
		return

	var speed: float = c.wn("knight", "speed", 5.2) * w.ground_mult(k.pos, "knight")
	if cmd.walk_target != Vector3.INF:
		k.walk_target = cmd.walk_target
	# what he is trying to do this tick: a velocity to move toward, not a position to jump to
	var want := Vector3.ZERO
	if cmd.move_dir.length_squared() > 0.001:
		k.walk_target = Vector3.INF
		var d: Vector3 = cmd.move_dir.normalized()
		want = d * speed
		k.yaw = SimWorld.yaw_toward(Vector3.ZERO, d, k.yaw)
	elif k.walk_target != Vector3.INF:
		var left: float = SimWorld.flat_dist(k.pos, k.walk_target)
		if left < 0.3:
			k.walk_target = Vector3.INF
		else:
			k.yaw = SimWorld.yaw_toward(k.pos, k.walk_target, k.yaw)
			var to: Vector3 = k.walk_target - k.pos
			to.y = 0.0
			# ease off over the last metre so a click walk settles instead of lunging past
			want = to.normalized() * speed * clampf(left / 1.2, 0.3, 1.0)
	var swinging: bool = k.swing_t >= 0.0
	if swinging:
		want *= c.wn("knight", "swing_move_mult", 0.55)
	var rate: float
	if want.length_squared() > 0.0001:
		rate = c.wn("knight", "accel", 46.0)
	elif swinging:
		rate = c.wn("knight", "swing_friction", 24.0)
	else:
		rate = c.wn("knight", "decel", 60.0)
	var dv: Vector3 = want - k.vel
	var dv_len: float = dv.length()
	var step_v: float = rate * dt
	if dv_len <= step_v:
		k.vel = want
	else:
		k.vel += dv / dv_len * step_v
	var from: Vector3 = k.pos
	var moved_to: Vector3 = w.push_out(from + k.vel * dt, 0.35)
	var moved: Vector3 = moved_to - from
	moved.y = 0.0
	# what the ground actually let him do is his velocity: he slides along a stone, he does not
	# keep pushing into it
	k.vel = moved / dt
	k.pos = moved_to

	# the sword: a committed swing, contact fires once at contact_at
	if cmd.strike and k.swing_t < 0.0:
		k.swing_t = 0.0
		k.swing_hit = false
		if cmd.has_cursor():
			k.yaw = SimWorld.yaw_toward(k.pos, cmd.cursor, k.yaw)
		# a short step into the swing: the sword has weight behind it
		var lunge: float = c.wn("knight", "lunge", 4.2)
		k.vel += Vector3(sin(k.yaw), 0.0, cos(k.yaw)) * lunge
		var cap: float = speed * 1.15
		if k.vel.length() > cap:
			k.vel = k.vel.normalized() * cap
	if k.swing_t >= 0.0:
		k.swing_t += dt
		if not k.swing_hit and k.swing_t >= c.wn("knight", "contact_at", 0.17):
			k.swing_hit = true
			_contact(w)
		if k.swing_t >= c.wn("knight", "swing_seconds", 0.44):
			k.swing_t = -1.0

	k.since_hit += dt
	k.invuln = maxf(0.0, k.invuln - dt)
	if k.since_hit > c.wn("knight", "regen_after", 5.0) and k.hp < k.max_hp:
		k.hp = minf(k.max_hp, k.hp + c.wn("knight", "regen_per_sec", 3.4) * dt)


static func _contact(w: SimWorld) -> void:
	var k: Entities.Knight = w.knight
	var c: ContentTables = w.content
	var reach: float = c.wn("knight", "reach", 1.35)
	var arc: float = c.wn("knight", "arc_rad", 0.9)
	var dmg: float = c.wn("knight", "sword_damage", 12.0)
	var fwd := Vector3(sin(k.yaw), 0.0, cos(k.yaw))
	for e: Entities.Enemy in w.enemies:
		if e.state == Entities.Enemy.State.DEAD or Damage.untouchable(e):
			continue
		var et: Types.EnemyType = w.enemy_type(e)
		var d: Vector3 = e.pos - k.pos
		d.y = 0.0
		var dist: float = d.length()
		if dist > reach + et.radius:
			continue
		if dist > 0.001 and fwd.angle_to(d) > arc:
			continue
		# positional, never a roll: behind it is a backstrike
		var efwd := Vector3(sin(e.yaw), 0.0, cos(e.yaw))
		var behind: bool = dist > 0.001 and efwd.dot(-d.normalized()) < -0.3
		var amount: float = dmg * (c.wn("knight", "backstrike_mult", 1.55) if behind else Damage.facing_mult(e, et, k.pos))
		Damage.to_enemy(w, e, amount, "Backstrike" if behind else "Sword", e.pos + Vector3(0.0, et.height, 0.0))
		if e.state == Entities.Enemy.State.SLEEP:
			e.state = Entities.Enemy.State.IDLE
			w.events.push("enemy_woke", {"pos": e.pos, "type": e.type_id})
	for g: Entities.Gate in w.gates:
		if g.open:
			continue
		if SimWorld.flat_dist(k.pos, g.pos) <= reach + g.width * 0.5:
			Damage.to_gate(w, g, dmg, "Sword", g.pos + Vector3(0.0, 1.2, 0.0))
