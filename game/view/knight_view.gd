## The gnome (owner verdict 2026-09-02: a gnome, not a knight). Built from primitives so his
## silhouette is honest at play distance: boots, a round tunic with a belt, a big nose, a white
## beard, a tall red cap that leans, a sword in the right hand, a round shield on the left arm.
## The class keeps its old name so the sim's "knight" record and this view stay one thing.
##
## He is animated from the sim's real velocity, not from "moving or not": he leans into a run
## and banks into a turn, strides at the pace he travels, plants his feet (a dust puff each
## step), breathes and glances about when he stands, and the cap and beard follow through on a
## spring so they overshoot and settle. The sword swing coils, cuts and recovers with a trail.
class_name KnightView
extends Node3D

const TOP_SPEED: float = 5.6
const TRAIL_LIFE: float = 0.2

var body: Node3D
var sword_pivot: Node3D
var shield_pivot: Node3D
var cap: Node3D
## Called on every footfall: (world position, 0..1 strength). The driver wires it to the dust.
var on_step: Callable = Callable()
var _tunic: MeshInstance3D
var _head: Node3D
var _beard: Node3D
var _walk_phase: float = 0.0
var _legs: Array[Node3D] = []
var _yaw: float = 0.0
var _yaw_set: bool = false
var _last_vel: Vector3 = Vector3.ZERO
var _lean: float = 0.0
var _bank: float = 0.0
var _last_step_half: int = 0
# spring state for the cap and the beard: pitch and roll offsets with their velocities
var _cap_x: float = 0.0
var _cap_xv: float = 0.0
var _cap_z: float = 0.0
var _cap_zv: float = 0.0
var _beard_x: float = 0.0
var _beard_xv: float = 0.0
var _flinch: float = 0.0
var _land_squash: float = 0.0
var _t: float = 0.0
var _blade: Node3D # the blade and guard: hidden while the sword is away
var _guard: Node3D
var _back_sword: Node3D # the sword as it rides on his back
var _armed_t: float = 0.0 # seconds the sword stays out after the last threat
var _sword_out: float = 0.0 # 0 sheathed .. 1 drawn, eased
var _idle_for: float = 0.0
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _trail_pts: Array = [] # [tip: Vector3, base: Vector3, age: float]
var reduced_motion: bool = false
var dodge_t: float = -1.0 # >0 while rolling (set by the driver)


func build(pal: PaletteData) -> void:
	var m_cap := _mat(pal.col("gnome_cap"), 0.9, 0.0)
	var m_tunic := _mat(pal.col("gnome_tunic"), 0.9, 0.0)
	var m_skin := _mat(pal.col("gnome_skin"), 0.8, 0.0)
	var m_beard := _mat(pal.col("gnome_beard"), 0.95, 0.0)
	var m_boot := _mat(pal.col("gnome_boot"), 0.9, 0.0)
	var m_belt := _mat(pal.col("gnome_belt"), 0.8, 0.0)
	var m_steel := _mat(pal.col("knight_steel"), 0.3, 0.7)
	# a thin rim of light on every surface lifts his silhouette off any ground at any zoom
	for m: StandardMaterial3D in [m_cap, m_tunic, m_skin, m_beard, m_boot, m_belt, m_steel]:
		m.rim_enabled = true
		m.rim = 0.35
		m.rim_tint = 0.4
	body = Node3D.new()
	add_child(body)
	# legs on hip pivots, so they can stride
	for sx: float in [-0.13, 0.13]:
		var hip := Node3D.new()
		hip.position = Vector3(sx, 0.3, 0.0)
		body.add_child(hip)
		var boot := _mesh(_box(0.16, 0.12, 0.26), m_boot)
		boot.position = Vector3(0.0, -0.24, 0.04)
		hip.add_child(boot)
		var leg := _mesh(_cyl(0.07, 0.2), m_tunic)
		leg.position = Vector3(0.0, -0.1, 0.0)
		hip.add_child(leg)
		_legs.append(hip)
	# tunic: a round belly with a belt
	var belly := SphereMesh.new()
	belly.radius = 0.3
	belly.height = 0.6
	belly.radial_segments = 12
	belly.rings = 6
	_tunic = _mesh(belly, m_tunic)
	_tunic.position = Vector3(0.0, 0.55, 0.0)
	_tunic.scale = Vector3(1.0, 1.05, 0.9)
	body.add_child(_tunic)
	var belt := _mesh(_cyl(0.305, 0.06), m_belt)
	belt.position = Vector3(0.0, 0.5, 0.0)
	body.add_child(belt)
	var buckle := _mesh(_box(0.08, 0.07, 0.03), m_steel)
	buckle.position = Vector3(0.0, 0.5, 0.29)
	body.add_child(buckle)
	# the head turns on its own pivot (he glances about when he stands)
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.9, 0.0)
	body.add_child(_head)
	var head := _mesh(_sphere(0.19), m_skin)
	head.position = Vector3(0.0, 0.05, 0.02)
	_head.add_child(head)
	var nose := _mesh(_sphere(0.06), m_skin)
	nose.position = Vector3(0.0, 0.03, 0.21)
	_head.add_child(nose)
	for sx: float in [-0.07, 0.07]:
		var eye := _mesh(_sphere(0.025), m_belt)
		eye.position = Vector3(sx, 0.09, 0.19)
		_head.add_child(eye)
	# the beard hangs from the chin on a pivot, so it swings
	_beard = Node3D.new()
	_beard.position = Vector3(0.0, 0.02, 0.12)
	_head.add_child(_beard)
	var beard := _mesh(_sphere(0.17), m_beard)
	beard.position = Vector3(0.0, -0.1, 0.0)
	beard.scale = Vector3(1.0, 1.25, 0.8)
	_beard.add_child(beard)
	# the cap: tall, pointed, leaning back a touch, springing about its base
	cap = Node3D.new()
	cap.position = Vector3(0.0, 0.14, -0.02)
	cap.rotation_degrees = Vector3(-12.0, 0.0, 4.0)
	_head.add_child(cap)
	var brim := _mesh(_cyl(0.22, 0.08), m_cap)
	brim.position = Vector3(0.0, 0.02, 0.0)
	cap.add_child(brim)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.2
	cone.height = 0.62
	cone.radial_segments = 10
	var point := _mesh(cone, m_cap)
	point.position = Vector3(0.0, 0.36, 0.0)
	cap.add_child(point)
	# sword arm
	sword_pivot = Node3D.new()
	sword_pivot.position = Vector3(0.34, 0.66, 0.0)
	body.add_child(sword_pivot)
	var arm := _mesh(_capsule(0.06, 0.26), m_tunic)
	arm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arm.position = Vector3(0.0, 0.0, 0.14)
	sword_pivot.add_child(arm)
	var hand := _mesh(_sphere(0.06), m_skin)
	hand.position = Vector3(0.0, 0.0, 0.28)
	sword_pivot.add_child(hand)
	var blade := _mesh(_box(0.06, 0.02, 0.8), m_steel)
	blade.position = Vector3(0.0, 0.0, 0.72)
	sword_pivot.add_child(blade)
	var guard := _mesh(_box(0.22, 0.04, 0.05), m_steel)
	guard.position = Vector3(0.0, 0.0, 0.32)
	sword_pivot.add_child(guard)
	_blade = blade
	_guard = guard
	# the same sword, sheathed across his back
	_back_sword = Node3D.new()
	_back_sword.position = Vector3(0.0, 0.62, -0.3)
	_back_sword.rotation_degrees = Vector3(0.0, 0.0, 38.0)
	body.add_child(_back_sword)
	var sb := _mesh(_box(0.06, 0.8, 0.02), m_steel)
	sb.position = Vector3(0.0, 0.25, 0.0)
	_back_sword.add_child(sb)
	var sg := _mesh(_box(0.2, 0.04, 0.04), m_steel)
	sg.position = Vector3(0.0, -0.14, 0.0)
	_back_sword.add_child(sg)
	var sh := _mesh(_cyl(0.035, 0.18), m_boot)
	sh.position = Vector3(0.0, -0.25, 0.0)
	_back_sword.add_child(sh)
	# shield arm: a pivot at the shoulder so the whole arm and shield swing with the stride
	shield_pivot = Node3D.new()
	shield_pivot.position = Vector3(-0.3, 0.62, 0.0)
	body.add_child(shield_pivot)
	var arm2 := _mesh(_capsule(0.06, 0.24), m_tunic)
	arm2.rotation_degrees = Vector3(0.0, 0.0, 70.0)
	arm2.position = Vector3(0.0, -0.02, 0.06)
	shield_pivot.add_child(arm2)
	var shield := _mesh(_cyl(0.24, 0.05), m_boot)
	shield.position = Vector3(-0.12, -0.06, 0.1)
	shield.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	shield_pivot.add_child(shield)
	var boss := _mesh(_cyl(0.07, 0.06), m_steel)
	boss.position = Vector3(-0.12, -0.06, 0.14)
	boss.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	shield_pivot.add_child(boss)
	sword_pivot.rotation_degrees = Vector3(-35.0, 0.0, 0.0)
	# the sword's trail lives in world space, so it hangs in the air where the blade passed
	_trail_mesh = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.mesh = _trail_mesh
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.vertex_color_use_as_albedo = true
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail.material_override = tm
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.top_level = true
	add_child(_trail)


## A hit landed on him: he rocks back and squashes, then rights himself.
func flinch(strength: float = 1.0) -> void:
	_flinch = clampf(maxf(_flinch, strength), 0.0, 1.5)


## Called per frame with the interpolated position, yaw, the swing phase (0..1 or -1) and the sim's
## velocity (metres per second on the ground plane).
func pose(p: Vector3, yaw: float, swing: float, vel: Vector3, down: float, delta: float, threat: bool = false) -> void:
	global_position = p
	_t += delta
	var dt: float = maxf(delta, 0.0001)
	# facing eases instead of snapping
	if not _yaw_set:
		_yaw = yaw
		_yaw_set = true
		_last_vel = vel
	var turn_before: float = _yaw
	_yaw = lerp_angle(_yaw, yaw, clampf(delta * 14.0, 0.0, 1.0))
	rotation.y = _yaw
	var turn_rate: float = angle_difference(turn_before, _yaw) / dt
	_flinch = maxf(0.0, _flinch - delta * 5.0)
	if down >= 0.0:
		body.rotation.x = lerpf(body.rotation.x, -PI * 0.5, clampf(delta * 6.0, 0.0, 1.0))
		body.rotation.z = lerpf(body.rotation.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		body.position.y = 0.35
		_fade_trail(delta, false)
		return
	if dodge_t > 0.0:
		# the roll: a full forward tumble, tucked, low to the ground
		var u: float = 1.0 - clampf(dodge_t / 0.32, 0.0, 1.0)
		body.rotation = Vector3(u * TAU, 0.0, 0.0)
		body.position = Vector3(0.0, 0.28 + sin(u * PI) * 0.12, 0.0)
		_sword_out = 0.0
		_blade.visible = false
		_guard.visible = false
		_back_sword.visible = true
		_fade_trail(delta, false)
		return
	vel.y = 0.0
	var spd: float = vel.length()
	var spd_n: float = clampf(spd / TOP_SPEED, 0.0, 1.25)
	var fwd := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var v_f: float = vel.dot(fwd)
	var v_r: float = vel.dot(right)
	var acc: Vector3 = (vel - _last_vel) / dt
	_last_vel = vel
	var a_f: float = clampf(acc.dot(fwd), -90.0, 90.0)
	var a_r: float = clampf(acc.dot(right), -90.0, 90.0)
	var calm: float = 0.0 if reduced_motion else 1.0
	# lean into a run (and a hair more while speeding up), bank into a turn
	var lean_t: float = clampf(v_f * 0.032 + a_f * 0.0012, -0.3, 0.42) * calm
	var bank_t: float = clampf(-v_r * 0.02 - turn_rate * 0.006 * spd_n, -0.3, 0.3) * calm
	_lean = lerpf(_lean, lean_t, 1.0 - exp(-delta * 16.0))
	_bank = lerpf(_bank, bank_t, 1.0 - exp(-delta * 12.0))
	# the stride follows the pace he really travels
	var idle_w: float = 1.0 - clampf(spd_n * 3.0, 0.0, 1.0)
	if spd > 0.25:
		_walk_phase += delta * (3.2 + spd * 1.7)
	# the sword is out while there is something to use it on, and for a few seconds after
	if threat or swing >= 0.0:
		_armed_t = 4.0
	else:
		_armed_t = maxf(0.0, _armed_t - delta)
	_sword_out = move_toward(_sword_out, 1.0 if _armed_t > 0.0 else 0.0, delta * 5.0)
	_blade.visible = _sword_out > 0.05
	_guard.visible = _sword_out > 0.05
	_back_sword.visible = _sword_out < 0.95
	# how goofy: all of it on a stroll, none of it in a fight
	var goof: float = (1.0 - _sword_out) * (0.0 if reduced_motion else 1.0)
	var s: float = sin(_walk_phase)
	var stride: float = clampf(spd_n, 0.0, 1.0)
	for i: int in _legs.size():
		var sgn: float = 1.0 if i == 0 else -1.0
		var tgt: float = s * (0.75 + 0.35 * goof) * stride * sgn
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, tgt, clampf(delta * 30.0, 0.0, 1.0))
		# the trailing foot lifts a little
		_legs[i].position.y = 0.3 + maxf(0.0, s * sgn) * 0.045 * stride
	# a footfall each time the stride crosses zero; a puff of dust where the foot lands
	var half: int = int(floorf(_walk_phase / PI))
	if half != _last_step_half:
		_last_step_half = half
		if stride > 0.35 and on_step.is_valid():
			var side: float = 1.0 if (half % 2) == 0 else -1.0
			on_step.call(p + right * side * 0.13 - fwd * 0.05, stride)
	# bob with each step, a breath when he stands
	var breath: float = sin(_t * 2.1)
	var bob: float = absf(s) * (0.065 + 0.11 * goof) * stride * calm
	body.position.y = lerpf(body.position.y, bob, clampf(delta * 24.0, 0.0, 1.0))
	body.position.z = 0.0
	body.rotation.x = _lean - _flinch * 0.32
	body.rotation.z = _bank + s * (0.04 + 0.13 * goof) * stride * calm
	body.rotation.y = 0.0
	_tunic.scale = Vector3(1.0 + 0.012 * breath * idle_w, 1.05 + 0.024 * breath * idle_w - _flinch * 0.1, 0.9 + 0.012 * breath * idle_w + _flinch * 0.06)
	# he glances about while standing, and the head counter-rolls with each stride
	var glance: float = (sin(_t * 0.55) * 0.5 + sin(_t * 1.3 + 1.7) * 0.3) * idle_w * 0.5 * calm
	_head.rotation.y = lerpf(_head.rotation.y, glance, clampf(delta * 5.0, 0.0, 1.0))
	_head.rotation.z = -s * (0.03 + 0.1 * goof) * stride * calm
	_head.rotation.x = -_lean * 0.5 + 0.02 * breath * idle_w
	# the shield arm swings against the sword arm's stride
	shield_pivot.rotation.x = lerpf(shield_pivot.rotation.x, -s * (0.5 + 0.7 * goof) * stride * calm, clampf(delta * 20.0, 0.0, 1.0))
	shield_pivot.rotation.z = 0.04 * breath * idle_w
	# cap and beard: sprung followers of his acceleration (they overshoot, then settle)
	var cap_tx: float = clampf(-a_f * 0.0028 - v_f * 0.014, -0.7, 0.45) * calm
	var cap_tz: float = clampf(-a_r * 0.0022 - v_r * 0.012, -0.5, 0.5) * calm
	var kx: float = 120.0
	var cx: float = 9.0
	_cap_xv += ((cap_tx - _cap_x) * kx - _cap_xv * cx) * dt
	_cap_x += _cap_xv * dt
	_cap_zv += ((cap_tz - _cap_z) * kx - _cap_zv * cx) * dt
	_cap_z += _cap_zv * dt
	_cap_x = clampf(_cap_x, -0.9, 0.7)
	_cap_z = clampf(_cap_z, -0.7, 0.7)
	cap.rotation = Vector3(deg_to_rad(-12.0) + _cap_x + 0.03 * breath * idle_w - _flinch * 0.25, 0.0, deg_to_rad(4.0) + _cap_z)
	var beard_t: float = clampf(a_f * 0.002 + v_f * 0.01, -0.5, 0.5) * calm
	_beard_xv += ((beard_t - _beard_x) * 150.0 - _beard_xv * 11.0) * dt
	_beard_x += _beard_xv * dt
	_beard.rotation.x = clampf(_beard_x, -0.7, 0.7)
	# the sword: a coiled windup, a fast cut, a long follow-through
	if swing >= 0.0:
		var t: float = swing
		var ang: float
		var twist: float
		var dip: float
		if t < 0.3:
			var u: float = t / 0.3
			u = u * u * (3.0 - 2.0 * u)
			ang = lerpf(-35.0, -105.0, u)
			twist = lerpf(0.0, 0.45, u)
			dip = u * 0.04
		elif t < 0.55:
			var u2: float = (t - 0.3) / 0.25
			u2 = 1.0 - (1.0 - u2) * (1.0 - u2) # fast out, easing off at the end
			ang = lerpf(-105.0, 48.0, u2)
			twist = lerpf(0.45, -0.75, u2)
			dip = lerpf(0.04, -0.03, u2)
		else:
			var u3: float = (t - 0.55) / 0.45
			u3 = u3 * u3 * (3.0 - 2.0 * u3)
			ang = lerpf(48.0, -35.0, u3)
			twist = lerpf(-0.75, 0.0, u3)
			dip = lerpf(-0.03, 0.0, u3)
		sword_pivot.rotation_degrees = Vector3(ang, twist * 18.0, 0.0)
		body.rotation.y = twist
		body.rotation.x += 0.22 * clampf(sin((t - 0.2) / 0.45 * PI), 0.0, 1.0)
		body.position.y += dip
		body.position.z = 0.1 * clampf(sin((t - 0.15) / 0.5 * PI), 0.0, 1.0)
		_head.rotation.y = -twist * 0.5
		_push_trail(t >= 0.3 and t <= 0.66)
	else:
		var hold_ang: float = lerpf(-5.0, -35.0, _sword_out)
		sword_pivot.rotation_degrees = Vector3(hold_ang + s * lerpf(55.0, 6.0, _sword_out) * stride * calm, 0.0, goof * (6.0 + s * 8.0 * stride))
		_push_trail(false)
		_quirk(delta, idle_w, goof)
	_fade_trail(delta, true)


## Idle character: after a few seconds still he scratches his beard, checks his cap, yawns and
## stretches, or shifts from foot to foot, a different one every few seconds. All on the pose; none
## of it touches the sim.
func _quirk(delta: float, idle_w: float, goof: float) -> void:
	if idle_w < 0.95 or goof < 0.5:
		_idle_for = 0.0
		return
	_idle_for += delta
	if _idle_for < 3.0:
		return
	var span: float = 5.0
	var k: float = (_idle_for - 3.0) / span
	var which: int = int(k) % 4
	var u: float = fmod(k, 1.0)
	var w: float = sin(u * PI) # in, hold, out
	w = clampf(w * 1.6, 0.0, 1.0)
	match which:
		0: # scratch the beard with the free hand
			sword_pivot.rotation_degrees = Vector3(lerpf(sword_pivot.rotation_degrees.x, -100.0, w), 0.0, 0.0)
			sword_pivot.rotation_degrees.x += sin(_t * 22.0) * 10.0 * w
			_head.rotation.x += 0.12 * w
		1: # check the cap
			sword_pivot.rotation_degrees = Vector3(lerpf(sword_pivot.rotation_degrees.x, -165.0, w), 0.0, 0.0)
			_head.rotation.x -= 0.25 * w
			cap.rotation.z += sin(_t * 9.0) * 0.18 * w
		2: # yawn and stretch
			body.rotation.x -= 0.2 * w
			_head.rotation.x -= 0.4 * w
			sword_pivot.rotation_degrees = Vector3(lerpf(sword_pivot.rotation_degrees.x, -175.0, w), 0.0, 0.0)
			shield_pivot.rotation.x = lerpf(shield_pivot.rotation.x, -2.9, w)
			_tunic.scale.y += 0.06 * w
		_: # shift from foot to foot, looking around
			body.rotation.z += sin(_t * 5.0) * 0.1 * w
			body.position.y += absf(sin(_t * 5.0)) * 0.04 * w
			_head.rotation.y += sin(_t * 2.2) * 0.7 * w


func _push_trail(active: bool) -> void:
	if not active:
		return
	var tip: Vector3 = sword_pivot.to_global(Vector3(0.0, 0.0, 1.12))
	var base_p: Vector3 = sword_pivot.to_global(Vector3(0.0, 0.0, 0.5))
	_trail_pts.append([tip, base_p, 0.0])


func _fade_trail(delta: float, _alive: bool) -> void:
	for pt: Array in _trail_pts:
		pt[2] = float(pt[2]) + delta
	while not _trail_pts.is_empty() and float(_trail_pts[0][2]) > TRAIL_LIFE:
		_trail_pts.pop_front()
	_trail_mesh.clear_surfaces()
	if _trail_pts.size() < 2:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for pt: Array in _trail_pts:
		var fade: float = clampf(1.0 - float(pt[2]) / TRAIL_LIFE, 0.0, 1.0)
		_trail_mesh.surface_set_color(Color(0.9, 0.95, 1.0, 0.0))
		_trail_mesh.surface_add_vertex(pt[1])
		_trail_mesh.surface_set_color(Color(1.0, 0.97, 0.85, 0.75 * fade * fade))
		_trail_mesh.surface_add_vertex(pt[0])
	_trail_mesh.surface_end()


static func _mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


static func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 6
	return s


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 4
	return c


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 10
	return c
