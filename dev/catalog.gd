extends RefCounted
## Literal paths keep scene dependencies auditable without loading their resources.
const GROUPS := ["Labs", "Existing reviews"]
const ENTRIES := [
    [
        {
            "title": "Player model",
            "path": "res://dev/labs/character/character.tscn",
            "description": "Inspect the existing player rig from any angle. Freeze a pose to check the joints or compare both sides.",
            "controls": [
                ["Drag / Wheel", "Orbit and zoom"],
                ["1 – 5", "Focus on the body, shoulder, elbow, hand or boot"],
                ["P", "Cycle poses"],
                ["Space / Period", "Pause and advance one frame"],
                ["K", "Show the skeleton"],
            ],
        },
        {
            "title": "First-person equipment",
            "path": "res://dev/labs/equipment/equipment.tscn",
            "description": "Try nine handheld items. Check your bearing, track a radio signal, reveal UV markings and throw flares or decoys.",
            "controls": [
                ["Wheel / G", "Change gear (Shift + G goes back)"],
                ["E", "Use the selected item"],
                ["H / J", "Swap hands or stow"],
                ["V / I", "Hold to inspect or lock the inspection pose"],
                ["F / T", "Toggle the flashlight or hold to check the watch"],
                ["1 – 3", "Start position, wall or edge"],
                ["K", "Show rig and clearance diagnostics"],
            ],
        },
        {
            "title": "Testing our guns",
            "path": "res://dev/labs/guns/guns.tscn",
            "description": "Compare the 1911, side-by-side shotgun and bolt-action hunting rifle. Group shots on paper or listen for hits on swinging steel.",
            "controls": [
                ["1 / 2 / 3", "Select pistol, double barrel or hunting rifle"],
                ["Left / Right mouse", "Fire or hold to aim down the sights"],
                ["R / B", "Reload or cycle the rifle bolt after each shot"],
                ["V / G", "Hold to inspect or toggle the shot plot"],
                ["T / Esc", "Clear the group or release the cursor"],
            ],
        },
        {
            "title": "Prop studio",
            "path": "res://dev/labs/props/props.tscn",
            "description": "Inspect one existing item at a time. Check its scale, materials and triangle count without loading the map.",
            "controls": [
                ["Left / Right", "Browse models"],
                ["Drag / Wheel", "Orbit and zoom"],
                ["M", "Compare original materials, clay and material IDs"],
                ["Space", "Toggle rotation"],
                ["1 – 3", "View from the front, side or top"],
            ],
        },
        {
            "title": "Movement",
            "path": "res://dev/labs/movement/movement.tscn",
            "description": "Compare Natural and Classic movement on slopes, stairs, curbs and low ceilings. Measure stopping distance on the marked flat lane.",
            "controls": [
                ["J / V", "Toggle jog or compare movement"],
                ["1–5", "Select a station"],
                ["Tab / X", "Next test or reverse direction"],
                ["WASD / Mouse", "Move and look around"],
                ["Shift / C / Space", "Sprint, crouch or jump"],
                ["P / R", "Change pack weight or retry"],
            ],
        },
        {
            "title": "NPC model Walks",
            "path": "res://dev/labs/threat/threat.tscn",
            "description": "Inspect NPC footwork, acceleration and cornering with the Crossroads character.",
            "controls": [
                ["Drag / Wheel", "Orbit and zoom"],
                ["1-5 / P", "Idle, walk, patrol, hurry, run / stop or resume"],
                ["T / Arrows", "Treadmill, figure eight or free steering"],
                ["R", "Rehearse starts, turns and stops"],
                ["S / N", "Slow motion / single step"],
                ["Space", "Pause or play"],
                ["L", "Change the light"],
                ["G", "Toggle the measurement grid"],
            ],
        },
        {
            "title": "Lighting",
            "path": "res://dev/labs/lighting/lighting.tscn",
            "description": "Check light direction and shadow detail on the Crossroads transit shelter. Keep the camera still to compare presets.",
            "controls": [
                ["Drag / Wheel", "Orbit and zoom"],
                ["L", "Cycle light presets"],
                ["Left / Right", "Turn the key light"],
                ["S", "Toggle shadows"],
                ["G", "Toggle the measurement grid"],
            ],
        },
        {
            "title": "Footstep audio",
            "path": "res://dev/labs/foley/foley.tscn",
            "description": "Compare the existing footstep recordings at different distances and walking speeds.",
            "controls": [
                ["A / B", "Select a recording to compare"],
                ["1 – 6", "Choose a surface"],
                ["Q / E", "Switch takes"],
                ["G / D / R", "Change gait, distance or room"],
                ["Enter / Space", "Play once or loop"],
            ],
        },
    ],
    [
        {
            "title": "Station interactions",
            "path": "res://dev/reviews/station/police_station_full_review.tscn",
            "description": "Walk through the furnished Crossroads station. Check doors, storage, power and interactions on the actual building.",
            "controls": [
                ["WASD / Mouse", "Move and look around"],
                ["E", "Interact"],
                ["P", "Cycle simulated repair tiers"],
                ["N", "Switch time of day"],
            ],
        },
        {
            "title": "Kitchen",
            "path": "res://dev/reviews/cooking/cooking_playtest.tscn",
            "description": "Test the hotplate, pantry and water supply. This playtest keeps its own temporary supplies.",
            "controls": [
                ["WASD / Mouse", "Move and look around"],
                ["E", "Collect provisions or use the kitchen"],
                ["Tab", "Open the pantry"],
                ["F4", "Clear the test session"],
            ],
        },
        {
            "title": "Field interface",
            "path": "res://dev/reviews/ui/field_showcase.tscn",
            "description": "Try five simulated expedition states, change the window size and inspect reduced motion.",
            "controls": [
                ["State buttons", "Choose a field condition"],
                ["Reduced motion", "Compare transitions"],
                ["Purchase", "Try the local transaction preview"],
            ],
        },
        {
            "title": "Doorway",
            "path": "res://dev/reviews/threat/dread_interior_fixture.tscn",
            "description": "Check the front door and rear exit of an isolated room without starting a mission.",
            "controls": [
                ["WASD / Mouse", "Move and look around"],
                ["E", "Open or close the front door"],
                ["R", "Return to the start"],
            ],
        },
        {
            "title": "Grass coverage",
            "path": "res://dev/reviews/vegetation/grass_coverage_review.tscn",
            "description": "Inspect grass density and movement from a flying camera. The timing sample prints in Godot’s Output panel.",
            "controls": [
                ["WASD / Q / E", "Move horizontally or change height"],
                ["F5", "Toggle moonlight"],
                ["F6", "Toggle grass interaction"],
                ["F7", "Start a ten-second frame sample"],
            ],
        },
        {
            "title": "Mature woodland",
            "path": "res://dev/reviews/vegetation/mature_woodland_review.tscn",
            "description": "Compare existing canopy variants, ground plants, dead trees and leaf fall from a fixed camera.",
            "controls": [
                ["Fixed view", "Compare silhouettes and spacing"],
                ["F9", "Return to the scene list"],
            ],
        },
        {
            "title": "Woodland details",
            "path": "res://dev/reviews/vegetation/woodland_story_review.tscn",
            "description": "Check the existing woodland dressing and the scale of the smaller environmental details.",
            "controls": [
                ["Fixed view", "Compare the placement of forest details"],
                ["F9", "Return to the scene list"],
            ],
        },
    ],
]
