@tool
extends RefCounted
## Keep the gardens open. Allow the old forest to reach the abandoned
## settlement from the hills, and carry willow stands along the floodplain.
const Roads = preload("res://scripts/terrain/verbove_streets.gd")
var grove := FastNoiseLite.new()
var clearing := FastNoiseLite.new()

func _init() -> void:
    grove.seed=1956
    grove.frequency=.008
    grove.fractal_octaves=4
    clearing.seed=1980
    clearing.frequency=.027
    clearing.fractal_octaves=3

func canopy(p: Vector2) -> float:
    var radial := (p*Vector2(1.08,1.0)).length()
    var border := smoothstep(380.,627.,radial)*.76
    var outer := smoothstep(170.,401.,radial)*.29
    var bank := 1.-smoothstep(12.,42.,absf(p.x-Roads.river_x(p.y)))
    var v := .87*grove.get_noise_2dv(p)+.36*clearing.get_noise_2dv(p)+outer+border+bank*.52
    return smoothstep(-.11,.75,v)
