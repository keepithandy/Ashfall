extends SceneTree
## --headless --script res://tests/smoke_patrol_briefing.gd
## Exercise the real briefing rows and map selection without loading a save or world.

class Village:
    extends Node3D
    func verbove_arrival() -> Vector3:
        return Vector3.ZERO

class Briefing:
    extends "res://scripts/levels/crossroads_expedition.gd"

    func _ready() -> void:
        _build_interface()
        player = CharacterBody3D.new()
        add_child(player)
        props = PROPS.new()
        add_child(props)
        props.safehouse = PROPS.SAFEHOUSE.new()
        props.add_child(props.safehouse)
        props.safehouse.storage_desk = StaticBody3D.new()
        props.safehouse.add_child(props.safehouse.storage_desk)

    func lines() -> Array[String]:
        open_view = "briefing"
        _render_panel()
        var result: Array[String] = []
        for label in rows.find_children("*","Label",true,false):
            result.append(label.text)
        return result

var failures := 0
var briefings_checked := 0

func _initialize() -> void:
    _run.call_deferred()

func _check(ok: bool,context: String) -> void:
    if not ok:
        failures += 1
        push_error(context)

func _verify(is_village: bool) -> void:
    var location := "Verbove" if is_village else "Crossroads"
    var world := Village.new() if is_village else Node3D.new()
    root.add_child(world)
    var panel := Briefing.new()
    world.add_child(panel)
    _check(panel.verbove==is_village,location+" map selection")
    _check(panel.profile.open_profile("user://briefing_fixture",true) and panel.profile.ephemeral,location+" memory-only profile")
    var warning := "Watch for a patrol in the village." if is_village else "Hostile activity on the northern road."
    var advice := " Crouch to reduce noise and use cover to break sight."
    for stage in ["before acceptance","searching","carrying the records"]:
        var context := location+" "+str(stage)
        if stage=="searching":
            _check(panel.profile.begin_run({}) and panel.ledger.begin(),context+" start")
        elif stage=="carrying the records":
            _check(panel.ledger.inspect("utility_records") and panel.ledger.take("utility_records",panel.ledger.OBJECTIVE),context+" pickup")
        var lines := panel.lines()
        var text := "\n".join(lines)
        _check(lines.count(warning+advice)==1 and text.count(advice)==1,context+" warning")
        _check(text.contains("northern road")!=is_village,context+" road reference")
        _check(text.contains("0.90 kg") and text.contains("File & store"),context+" objective instructions")
        if stage=="carrying the records":
            _check(text.contains("Records & Evidence desk"),context+" destination")
        briefings_checked += 1
    world.free()

func _run() -> void:
    _verify(true)
    _verify(false)
    _check(briefings_checked==6,"Expected three briefing states in each location")
    if failures>0:
        quit(1)
        return
    print("PATROL_BRIEFING_PASS: Verbove and Crossroads before acceptance, during search and carrying records")
    quit(0)
