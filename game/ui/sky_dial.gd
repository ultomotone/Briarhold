## The clock as a picture: a half-disc horizon with the sun crossing it by day and the moon by
## night, and the day number under it. No bars, no digits. The dusk edge warms as nightfall nears.
class_name SkyDial
extends Control

var pal: PaletteData
var _day: int = 1
var _t: float = 0.0 # 0..1 over the whole cycle
var _day_frac: float = 0.6 # where in the cycle the day ends
var _night: bool = false
var _dusk: float = 0.0 # 0..1, rising through the last minutes of day


func setup(p: PaletteData) -> void:
	pal = p
	custom_minimum_size = Vector2(190.0, 92.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_clock(c: Clock) -> void:
	_day = c.day
	_t = c.time / c.cycle()
	_day_frac = c.day_seconds / c.cycle()
	_night = c.is_night()
	_dusk = clampf(1.0 - c.seconds_to_dusk() / 150.0, 0.0, 1.0) if not _night else 0.0
	queue_redraw()


func _draw() -> void:
	if pal == null:
		return
	var w: float = size.x
	var cx: float = w * 0.5
	var base_y: float = size.y - 26.0
	var r: float = minf(cx - 10.0, base_y - 8.0)
	var glass: Color = pal.col("hud_glass")
	glass.a = 0.5
	# the sky half-disc
	var pts := PackedVector2Array()
	for i: int in 25:
		var a: float = PI + PI * float(i) / 24.0
		pts.append(Vector2(cx + cos(a) * r, base_y + sin(a) * r))
	draw_colored_polygon(pts, glass)
	var edge: Color = pal.col("hud_accent").lerp(pal.col("sky_horizon_dusk"), _dusk)
	edge.a = 0.55
	draw_arc(Vector2(cx, base_y), r, PI, TAU, 40, edge, 2.0)
	draw_line(Vector2(cx - r - 6.0, base_y), Vector2(cx + r + 6.0, base_y), Color(1.0, 1.0, 1.0, 0.25), 1.5)
	# one body at a time on its own arc: the sun by day, the moon by night
	var frac: float
	if not _night:
		frac = _t / maxf(0.01, _day_frac)
	else:
		frac = (_t - _day_frac) / maxf(0.01, 1.0 - _day_frac)
	var ang: float = PI + PI * clampf(frac, 0.0, 1.0)
	var at := Vector2(cx + cos(ang) * r * 0.86, base_y + sin(ang) * r * 0.86)
	if not _night:
		var sun: Color = pal.col("sun_day").lerp(pal.col("sun_dusk"), _dusk)
		draw_circle(at, 9.0, sun)
		for k: int in 8:
			var ra: float = float(k) / 8.0 * TAU
			draw_line(at + Vector2(cos(ra), sin(ra)) * 12.0, at + Vector2(cos(ra), sin(ra)) * 16.0, Color(sun.r, sun.g, sun.b, 0.7), 1.5)
	else:
		var moon: Color = Color(0.86, 0.9, 1.0)
		draw_circle(at, 8.5, moon)
		draw_circle(at + Vector2(3.5, -2.0), 7.5, Color(glass.r * 0.5, glass.g * 0.5, glass.b * 0.6, 1.0))
	var font: Font = ThemeDB.fallback_font
	var txt: String = "Day %d" % _day
	var sz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	draw_string(font, Vector2(cx - sz.x * 0.5, size.y - 6.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 1.0, 1.0, 0.85))
