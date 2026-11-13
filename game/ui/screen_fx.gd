## Full-screen finish between the world and the HUD: a soft vignette that deepens at night, and a
## red edge that flashes when he is hit and pulses while his health is low. No input: it never
## takes the cursor and never intercepts a click.
class_name ScreenFx
extends CanvasLayer

var _rect: ColorRect
var _mat: ShaderMaterial
var _hurt: float = 0.0
var _t: float = 0.0
var reduced_motion: bool = false


func build() -> void:
	layer = 2
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	add_child(_rect)


## He was hit: the edges flash red, harder for a harder hit.
func hurt(strength: float) -> void:
	if reduced_motion:
		return
	_hurt = clampf(maxf(_hurt, strength), 0.0, 1.0)


func update(delta: float, hp_frac: float, darkness: float) -> void:
	_t += delta
	_hurt = maxf(0.0, _hurt - delta * 1.8)
	var low: float = clampf((0.38 - hp_frac) / 0.38, 0.0, 1.0)
	var pulse: float = 0.0 if reduced_motion else low * (0.55 + 0.45 * sin(_t * 4.2))
	_mat.set_shader_parameter("vignette", 0.26 + 0.28 * darkness)
	_mat.set_shader_parameter("hurt", clampf(_hurt + pulse * 0.45, 0.0, 1.0))


const SHADER: String = """
shader_type canvas_item;
uniform float vignette = 0.3;
uniform float hurt = 0.0;
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	uv.x *= 0.88;
	float r = dot(uv, uv);
	float v = smoothstep(0.3, 1.7, r);
	vec3 col = mix(vec3(0.015, 0.02, 0.04), vec3(0.72, 0.05, 0.03), clamp(hurt, 0.0, 1.0));
	float a = v * vignette;
	a = max(a, v * hurt * 0.8);
	COLOR = vec4(col, a);
}
"""
