extends RefCounted
## The north classroom is stripped. Only the south room still faces a board.

const BOARD := -PI * .5
# Studio table 1.60 x .76 x .85 m, chair seat .46 m above the floor.
# The smaller furniture gives a 1.20 x .51 m top at .64 m and a .36 m seat.
const TABLE := Vector3(.75, .84, .60)
const CHAIR := Vector3(.82, .78, .82)

func build(k) -> void:
    # Drawers face the teacher. Keep the entire writing wall accessible.
    k.reuse("office_desk", Vector3(-11.84, 0, 1.39), BOARD)
    k.reuse("wooden_dining_chair", Vector3(-12.29, 0, 1.12), -BOARD - .06)

    # Two rows with a central aisle to the board. Two chairs have gone missing.
    k.reuse("dining_table", Vector3(-10.02, 0, -3.21), BOARD, TABLE)
    k.reuse("wooden_dining_chair", Vector3(-9.67, 0, -3.51), BOARD, CHAIR)
    k.reuse("wooden_dining_chair", Vector3(-9.66, 0, -2.91), BOARD + .06, CHAIR)
    k.reuse("dining_table", Vector3(-10.02, 0, -.16), BOARD, TABLE)
    k.reuse("wooden_dining_chair", Vector3(-9.67, 0, .14), BOARD - .03, CHAIR)

    k.reuse("dining_table", Vector3(-7.92, 0, -3.18), BOARD + .02, TABLE)
    # The last seat was pulled away from its desk and left facing the door.
    k.reuse("wooden_dining_chair", Vector3(-7.01, 0, -3.07), .12, CHAIR)
    k.reuse("dining_table", Vector3(-7.96, 0, -.20), BOARD - .05, TABLE)
    k.reuse("wooden_dining_chair", Vector3(-7.59, 0, -.49), BOARD - .05, CHAIR)
    k.reuse("wooden_dining_chair", Vector3(-7.56, 0, .10), BOARD + .17, CHAIR)
