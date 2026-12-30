extends RefCounted
## Tower-local dimensions, metres. +Z faces the quarry-road approach.
## Both the baked steelwork and player traversal use these stations.
const TANK_RADIUS := 1.502
const ROOF := 16.218
const LADDER := 1.814
const RAIL := .269
const GRIP := .172
const FIRST_RUNG := .268
const RUNG_COUNT := 54
const PITCH := (ROOF-.055-FIRST_RUNG)/(RUNG_COUNT-1)
const FEET := LADDER+.464
const LANDING := .644
const TOP := ROOF+.035
const BASE := -.061
const SPEED := 1.49
const DESCENT := 1.69
const RAIL_END := ROOF+1.012
