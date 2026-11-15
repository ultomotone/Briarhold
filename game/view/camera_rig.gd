## Angled overhead camera centred on the knight. Yaw turns in 45-degree steps (Z/V) or freely
## while the middle mouse button is held and dragged (sideways turns, up and down tilts); the
## wheel zooms. The cursor stays free: the mouse is never captured, by law.
##
## The frame moves with him: it leads a little in the direction he runs (so he sees where he is
## going), eases back when he stops, widens a touch at speed and when the squad spreads, and
## shakes on a heavy hit (trauma decays quickly, never a wobble that lingers).
class_name CameraRig
extends Node3D

const DIST_MIN: float = 6.0
const DIST_MAX: float = 46.0
const PITCH_MIN: float = 8.0
const PITCH_MAX: float = 82.0
const BASE_FOV: float = 48.0
const LEAD_MAX: float = 2.4

var cam: Camera3D
var yaw_target: float = 0.0
var yaw: float = 0.0
var pitch_deg: float = 48.0
var pitch_target: float = 48.0
var dist: float = 12.0
var dist_target: float = 12.0
var focus: Vector3 = Vector3.ZERO
var reduced_motion: bool = false
var trauma: float = 0.0
var behind: bool = false # B: a low camera that stays behind him, third-person
var _saved_pitch: float = 48.0
var _saved_dist: float = 12.0
var _lead: Vector3 = Vector3.ZERO
var _spread: float = 0.0
var _fov_extra: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = BASE_FOV
	cam.near = 0.1
	cam.far = 600.0
	add_child(cam)
	cam.current = true


func turn(steps: int) -> void:
	yaw_target += float(steps) * PI * 0.25


## One wheel notch. Steps scale with the distance so the far end is reached in a few notches
## and the near end stays fine-grained.
func zoom(notches: float) -> void:
	dist_target = clampf(dist_target * pow(1.14, notches), DIST_MIN, DIST_MAX)


## Middle-button drag: pixels moved since the last motion event.
func orbit(rel: Vector2) -> void:
	yaw_target -= rel.x * 0.0065
	pitch_target = clampf(pitch_target + rel.y * 0.22, PITCH_MIN, PITCH_MAX)


## Toggle the low follow camera: it drops behind him and swings round as he turns. Back again
## restores the overhead view he had.
func toggle_behind() -> void:
	behind = not behind
	if behind:
		_saved_pitch = pitch_target
		_saved_dist = dist_target
		pitch_target = 14.0
		dist_target = minf(dist_target, 7.5)
	else:
		pitch_target = _saved_pitch
		dist_target = _saved_dist


## While the follow camera is on: ease round to sit behind where he faces.
func track_facing(yaw_face: float, delta: float) -> void:
	if behind and not reduced_motion:
		yaw_target = lerp_angle(yaw_target, yaw_face + PI, clampf(delta * 1.8, 0.0, 1.0))


## A jolt: 0.1 is a nudge, 0.5 a thump, 1.0 is the ground giving way. Adds up, capped at 1.
func add_trauma(amount: float) -> void:
	if reduced_motion:
		return
	trauma = clampf(trauma + amount, 0.0, 1.0)


## target: where to look; vel: his velocity (the frame leads along it); spread: how far the squad
## has strayed from him, metres (the frame pulls back to keep them in view).
func follow(target: Vector3, delta: float, vel: Vector3 = Vector3.ZERO, spread: float = 0.0) -> void:
	_t += delta
	var k: float = 1.0 if reduced_motion else clampf(delta * 9.0, 0.0, 1.0)
	var ease_k: float = 1.0 if reduced_motion else clampf(delta * 8.0, 0.0, 1.0)
	if not reduced_motion:
		var flat := Vector3(vel.x, 0.0, vel.z)
		var want: Vector3 = flat.normalized() * minf(flat.length() * 0.38, LEAD_MAX) if flat.length() > 0.3 else Vector3.ZERO
		# the lead builds slowly and lets go slowly: it must never read as the camera swaying
		_lead = _lead.lerp(want, clampf(delta * (2.2 if want != Vector3.ZERO else 1.4), 0.0, 1.0))
		_spread = lerpf(_spread, clampf(spread, 0.0, 14.0), clampf(delta * 1.5, 0.0, 1.0))
		_fov_extra = lerpf(_fov_extra, clampf(flat.length() / 5.6, 0.0, 1.0) * 2.5, clampf(delta * 3.0, 0.0, 1.0))
	focus = focus.lerp(target + _lead, k) if focus != Vector3.ZERO else target
	yaw = lerp_angle(yaw, yaw_target, ease_k)
	pitch_deg = lerpf(pitch_deg, pitch_target, ease_k)
	var d_goal: float = dist_target * (1.0 + clampf((_spread - 4.0) / 10.0, 0.0, 1.0) * 0.12)
	dist = lerpf(dist, d_goal, 1.0 if reduced_motion else clampf(delta * 6.0, 0.0, 1.0))
	var p: float = deg_to_rad(pitch_deg)
	var off := Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * dist
	global_position = focus + off
	cam.look_at(focus + Vector3(0.0, 0.6, 0.0), Vector3.UP)
	cam.fov = BASE_FOV + _fov_extra
	# the shake: trauma squared, so small hits are felt and big ones are big
	trauma = maxf(0.0, trauma - delta * 1.7)
	if trauma > 0.001:
		var amt: float = trauma * trauma
		cam.h_offset = (sin(_t * 47.0) + sin(_t * 31.0 + 1.3) * 0.6) * 0.16 * amt
		cam.v_offset = (sin(_t * 53.0 + 2.1) + sin(_t * 37.0) * 0.6) * 0.16 * amt
		cam.rotate_object_local(Vector3.FORWARD, sin(_t * 41.0) * 0.03 * amt)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0


## The ground-plane forward the knight's WASD is relative to.
func forward() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()


## Screen-right: forward x up. (It was the mirror of this; D walked left. Owner verdict 2026-09-02.)
func right() -> Vector3:
	var f: Vector3 = forward()
	return Vector3(-f.z, 0.0, f.x)
