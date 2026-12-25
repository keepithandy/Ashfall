extends Node3D
## Flat reference surface. Add project geometry under Obstacles in this scene.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const Player = preload("res://scripts/levels/exploration_player.gd")
const Rules = preload("res://scripts/levels/crossroads_run_rules.gd")
@onready var player: Player = $Player
@onready var hud := LabHud.new()
var _weight := 0
var _refresh := 0.0

func _ready() -> void:
    # Match the visible metre grid to the collision surface.
    $StudioStage.configure(10.0)
    $StudioStage.floor_mesh.scale = Vector3.ONE * 6.0
    $StudioStage.floor_material.set_shader_parameter("cell_width", 1.0 / 6.0)
    $StudioStage.floor_material.set_shader_parameter("turntable", false)
    add_child(hud)
    hud.setup("Movement", "WASD   Move     Shift   Sprint     C   Crouch     Space   Jump     P   Pack weight     R   Return to start     Esc   Cursor")
    player.arrival_reset.connect(_look_at_grid)
    player.set_arrival(Vector3(0, 0.04, 0), 0.0)

func _look_at_grid() -> void:
    player.pitch = deg_to_rad(-12.0)
    player.head.rotation.x = player.pitch

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_P:
        _weight = 0 if _weight >= Rules.PACK_GRAMS else _weight + Rules.PACK_GRAMS / 2
        player.mobility_scale = Rules.mobility(_weight)
        player.sprint_cost_scale = Rules.stamina_cost(_weight)
        player.reset_arrival()

func _physics_process(delta: float) -> void:
    if player.position.y < -1.0:
        player.reset_arrival()
    _refresh -= delta
    if _refresh <= 0:
        _refresh = 0.1
        var speed := Vector2(player.velocity.x, player.velocity.z).length()
        var distance := Vector2(player.position.x, player.position.z).length()
        hud.set_readout("Speed   %.2f m/s     Pack   %.1f kg\nFrom start   %.2f m     Stamina   %.0f%%" % [speed, _weight / 1000.0, distance, player.stamina])
