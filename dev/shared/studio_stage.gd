extends Node3D
## A metre-scale inspection stage shared by the character and prop labs.
## Keep the subject's authored scale. Resize the floor and shadow coverage instead.

const LIGHTS := ["Studio", "Tungsten", "Raking"]
@onready var key: DirectionalLight3D = $Key
@onready var fill: DirectionalLight3D = $Fill
@onready var rim: DirectionalLight3D = $Rim
@onready var floor_mesh: MeshInstance3D = $Floor
@onready var floor_material: ShaderMaterial = floor_mesh.material_override
@onready var environment: Environment = $WorldEnvironment.environment

var light_name: String = LIGHTS[0]
var grid_visible := true
var grid_spacing := 0.2

func _ready() -> void:
    configure(2.0)
    _apply_lighting()

func configure(span_metres: float) -> void:
    var size := maxf(0.001, span_metres)
    floor_mesh.scale = Vector3.ONE * size
    key.directional_shadow_max_distance = size * 6.0
    # Choose a readable 1, 2 or 5 subdivision near one tenth of the subject.
    var step := size / 10.0
    var decade := pow(10.0, floorf(log(step) / log(10.0)))
    for multiplier in [1.0, 2.0, 5.0, 10.0]:
        grid_spacing = decade * multiplier
        if step < grid_spacing * 1.5:
            break
    floor_material.set_shader_parameter("cell_width", grid_spacing / size)

func toggle_grid() -> void:
    grid_visible = not grid_visible
    floor_material.set_shader_parameter("show_grid", grid_visible)

func cycle_lighting() -> void:
    light_name = LIGHTS[(LIGHTS.find(light_name) + 1) % LIGHTS.size()]
    _apply_lighting()

func _apply_lighting() -> void:
    var raking := light_name == "Raking"
    var warm := light_name == "Tungsten"
    key.rotation_degrees = Vector3(-15, -79, 0) if raking else Vector3(-47, -36, 0)
    key.light_color = Color("ffbd83") if warm else Color("fff7ef")
    key.light_energy = 1.20 if raking else 0.90
    fill.light_energy = 0.09 if raking else (0.20 if warm else 0.37)
    rim.light_energy = 0.26 if raking else 0.56
    environment.ambient_light_energy = 0.18 if raking else (0.32 if warm else 0.40)
