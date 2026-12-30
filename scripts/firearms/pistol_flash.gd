extends MeshInstance3D
## A small, short-lived volume at the 1911 muzzle. No scene-wide post effects.
const Flash = preload("res://scripts/firearms/pistol_flash.gdshader")
const LIFETIME := 0.165
const MUZZLE := Vector3(0.0, 0.002, -0.165)
const SIZE := 0.20

var _surface := ShaderMaterial.new()
var _spill := OmniLight3D.new()
var _rng := RandomNumberGenerator.new()
var _elapsed := LIFETIME
var _launch := Transform3D.IDENTITY
var _shape := Basis.IDENTITY
var _drift := Vector3.ZERO

func _ready() -> void:
    top_level = true
    visible = false
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var box := BoxMesh.new()
    box.size = Vector3.ONE
    mesh = box
    # Generate one small, seamless turbulence map per viewmodel, never per shot.
    var noise := FastNoiseLite.new()
    noise.frequency = 0.066
    noise.fractal_octaves = 4
    var field := ImageTexture.create_from_image(noise.get_seamless_image(192, 192))
    _surface.shader = Flash
    _surface.set_shader_parameter("field", field)
    material_override = _surface
    _spill.light_color = Color("ffd49d")
    _spill.omni_range = 0.83
    _spill.position.z = 0.24
    add_child(_spill)

func ignite() -> void:
    _elapsed = 0.0
    visible = true
    var size := SIZE * _rng.randf_range(0.84, 1.10)
    _shape = Basis(Vector3.FORWARD, _rng.randf() * TAU).scaled(Vector3.ONE * size)
    _drift = Vector3(_rng.randf_range(-0.014, 0.014), 0.038, 0.0)
    _surface.set_shader_parameter("offset", Vector2(_rng.randf(), _rng.randf()))

func advance(dt: float, gun: Transform3D) -> void:
    if not visible:
        return
    if _elapsed >= LIFETIME:
        visible = false
        return
    # Sample ignition before advancing the clock so low FPS cannot skip it.
    var t := _elapsed / LIFETIME
    if _elapsed < 0.023:
        _launch = gun * Transform3D(_shape, MUZZLE)
    # Keep the fading gas in the air as the gun returns from recoil.
    global_transform = _launch.scaled_local(Vector3.ONE * (1.0 + 0.37 * t)) \
        .translated_local(Vector3(0, 0, -0.5 - 0.22 * t)).translated(_drift * t)
    _surface.set_shader_parameter("age", _elapsed)
    _spill.visible = _elapsed < 0.027
    # The movement lab scales held items towards the eye. Match the illumination.
    _spill.light_energy = 1.25 * gun.basis.x.length_squared() * pow(maxf(0.0, 1.0 - _elapsed / 0.027), 2)
    _elapsed += dt
