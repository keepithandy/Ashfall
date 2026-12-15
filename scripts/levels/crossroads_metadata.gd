extends RefCounted
## Shared metadata contract for live Crossroads interactions.
##
## Keeping these keys in one place prevents a typo in an authored prop from
## silently disconnecting it from the field controller or police-station UI.

const TARGET: StringName = &"expedition_target"
const POLICE_SERVICE: StringName = &"police_service"
const POLICE_FIXTURE: StringName = &"police_fixture"
const POLICE_UTILITY: StringName = &"police_utility"
const POLICE_STATION_DOOR: StringName = &"police_station_door"
const SAFEHOUSE_STATION: StringName = &"safehouse_station"
const SAFEHOUSE_UTILITY: StringName = &"safehouse_utility"
const SAFEHOUSE_CONTROL: StringName = &"safehouse_control"
const DRAWER_OPEN: StringName = &"drawer_open"
const DRAWER_MOVING: StringName = &"drawer_moving"
const SWITCH_ON: StringName = &"switch_on"
const CLUE_TITLE: StringName = &"clue_title"
const CLUE_TEXT: StringName = &"clue_text"
const ITEM_ID: StringName = &"item_id"
const READY_USE_ID: StringName = &"ready_use_id"
const STAGING_ITEM: StringName = &"staging_item"
const INSPECTION_ID: StringName = &"inspection_id"
const INSPECTION_OPEN: StringName = &"inspection_open"

static func set_target(node: Object, value: String) -> void:
    node.set_meta(TARGET,value)

static func target(node: Object, fallback: String = "") -> String:
    return str(node.get_meta(TARGET,fallback))

static func has_target(node: Object) -> bool:
    return node.has_meta(TARGET)
