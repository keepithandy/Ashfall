extends RefCounted
## AF05.1 / House Plans 05 with the exposure and planting from 06.
## Offline source. X runs right and +Z runs to the street from the inside rear-left corner.
## Rooms: id, x, z, width, depth (cm). Doors: id, kind, swing, x, z, width, depth.
## Windows: id, side, centre, width, sill, height, room. Fixtures: type, room, face,
## x, z, width, depth, use. Door stances: opening, room, x, z. These schedules use cm.
## Vectors and rectangles are metres. Plant, trunk and fall vectors hold X, Z and radius.
## Paving: name, bounds, relative height, then riser count, start, end and end height.

## S04 · Sunday bowls. Plan 83, condition A64.
const S04 := {
    "id": "S04", "file": "s04_sunday_bowls", "kind": "sunday_bowls",
    "size": Vector2(7.82, 8.92), "wall": 0.34,
    "origin": Vector3(-35.89500000, 0.94, 144.91000000), "yaw": 1.5707963268,
    "rooms": [
        ["entry", 0, 737, 420, 155],
        ["day", 0, 252, 420, 473],
        ["kitchen", 0, 0, 420, 240],
        ["bed1", 432, 0, 350, 358],
        ["bed2", 432, 587, 350, 305],
        ["wash", 586, 370, 196, 205],
        ["lobby", 432, 370, 142, 205]
    ],
    "doors": [
        ["D01", "pair", "N", 224, 892, 176, 34],
        ["D02", "pair", "N", 26, -34, 176, 34],
        ["D03", "open", "N", 198, 725, 180, 12],
        ["D04", "open", "N", 128, 240, 184, 12],
        ["D05", "leaf", "E", 574, 418, 12, 90],
        ["D06", "leaf", "E", 420, 604, 12, 96],
        ["D07", "leaf", "N", 452, 358, 96, 12],
        ["D08", "open", "E", 420, 386, 12, 136]
    ],
    "windows": [
        ["W01", "N", 607, 136, 88, 136, "bed1"],
        ["W02", "S", 598, 128, 88, 136, "bed2"],
        ["W03", "S", 126, 110, 100, 124, "entry"],
        ["W04", "W", 357, 104, 90, 136, "day"],
        ["W05", "W", 598, 104, 90, 136, "day"],
        ["W06", "E", 497, 64, 158, 64, "wash"],
        ["W07", "W", 96, 120, 100, 124, "kitchen"]
    ],
    "fixtures": [
        ["single", "bed1", "S", 435, 4, 96, 200, "mother"],
        ["single", "bed1", "S", 683, 4, 96, 200, "daughter"],
        ["wardrobe", "bed1", "N", 633, 293, 144, 62, "shared clothes"],
        ["night", "bed1", "S", 535, 5, 38, 38, ""],
        ["night", "bed1", "S", 640, 5, 38, 38, ""],
        ["single", "bed2", "W", 578, 592, 200, 96, "grandmother"],
        ["wardrobe", "bed2", "E", 435, 747, 62, 140, "clothes"],
        ["night", "bed2", "W", 738, 693, 38, 38, ""],
        ["seat", "bed2", "N", 713, 826, 62, 62, "reading by the street window"],
        ["shower", "wash", "S", 695, 371, 86, 84, ""],
        ["basin", "wash", "N", 588, 531, 50, 43, ""],
        ["wc", "wash", "W", 714, 532, 67, 40, ""],
        ["cold", "kitchen", "S", 222, 2, 60, 62, ""],
        ["worktop", "kitchen", "S", 282, 2, 136, 62, ""],
        ["sink", "kitchen", "W", 356, 64, 62, 60, ""],
        ["worktop", "kitchen", "W", 356, 124, 62, 46, ""],
        ["cooker", "kitchen", "W", 356, 170, 62, 60, ""],
        ["pantry", "kitchen", "N", 2, 185, 109, 54, "bowl dresser"],
        ["dining", "day", "E", 104, 534, 76, 125, "family meals"],
        ["chair", "day", "E", 54, 542, 44, 44, "meal"],
        ["chair", "day", "E", 54, 605, 44, 44, "meal"],
        ["chair", "day", "W", 186, 574, 44, 44, "meal"],
        ["sofa", "day", "E", 4, 266, 84, 197, "sitting"],
        ["cupboard", "entry", "N", 93, 850, 99, 40, "low shoe storage"],
        ["coat", "entry", "E", 2, 760, 45, 120, "outdoor clothes"]
    ],
    "paving": [
        ["front landing", Rect2(2.07, 9.26, 2.5, 1.85), 0.0],
        ["gate pad", Rect2(3.25, 11.11, 1.32, 1.335), 0.0],
        ["rear landing", Rect2(0.02, -2.54, 2.24, 2.2), 0.0],
        ["rear return", Rect2(2.26, -2.54, 0.0135, 1.32), 0.0],
        ["yard steps", Rect2(2.2735, -2.54, 0.96, 1.32), 0.0, 4, Vector2(2.2735, -1.88), Vector2(3.2335, -1.88), -0.59],
        ["foot turn", Rect2(3.2335, -2.54, 1.3365, 1.32), -0.59],
        ["rear link", Rect2(3.25, -3.765, 1.32, 1.225), -0.59]
    ],
    "street_run": 0.35, "drain": [Vector2(-1.49, 2.895), Vector2(-1.49, -1.805)],
    "fence": [
        [Vector2(1.76, 12.445), Vector2(-2.09, 12.445)],
        [Vector2(-2.09, 12.445), Vector2(-2.09, -3.105)],
        [Vector2(-2.09, -3.105), Vector2(1.41, -3.105)],
        [Vector2(6.06, 12.445), Vector2(9.91, 12.445)],
        [Vector2(9.91, 12.445), Vector2(9.91, -3.105)],
        [Vector2(9.91, -3.105), Vector2(6.41, -3.105)]
    ],
    "exposure": [Vector2(4.5, 9.26), Vector2(4.93, 8.4), Vector2(4.59, 7.82), Vector2(5.44, 5.85), Vector2(7.22, 6.38), Vector2(8.16, 5.04), Vector2(8.16, 9.26)],
    "trunks": [],
    "growth": [
        Vector3(6.82, 9.65, 0.28), Vector3(5.88, 9.81, 0.17), Vector3(5.5, 9.97, 0.29),
        Vector3(6.44, 10.17, 0.29), Vector3(6.09, 10.69, 0.34), Vector3(5.11, 10.51, 0.2),
        Vector3(6.51, 9.76, 0.13), Vector3(6.19, 9.78, 0.22), Vector3(6.75, 10.9, 0.2),
        Vector3(6.69, 10.52, 0.17), Vector3(8.62, 5.36, 0.17), Vector3(8.89, 5.58, 0.28),
        Vector3(9.17, 3.95, 0.34), Vector3(9.22, 4.92, 0.24), Vector3(9.2, 4.54, 0.21),
        Vector3(8.64, 6.31, 0.26), Vector3(9.5, 5.55, 0.22), Vector3(8.46, 3.3, 0.27),
        Vector3(7.96, -0.94, 0.19), Vector3(8.87, -0.34, 0.21), Vector3(8.94, -1.65, 0.2),
        Vector3(9.5, -0.13, 0.23), Vector3(8.18, -1.29, 0.15), Vector3(8.08, -0.65, 0.17),
        Vector3(8.41, 0.88, 0.18), Vector3(8.63, -0.84, 0.17), Vector3(8.75, -1.18, 0.17),
        Vector3(9.31, -0.6, 0.19), Vector3(7.64, -0.62, 0.24), Vector3(8.43, -0.97, 0.14),
        Vector3(8.56, 0.12, 0.12), Vector3(9.46, 0.42, 0.21), Vector3(8.54, -0.55, 0.14),
        Vector3(-0.7, 10.53, 0.11), Vector3(-1.21, 10.77, 0.11), Vector3(-1.87, 10.35, 0.18),
        Vector3(-0.66, 10.04, 0.19), Vector3(-1.64, 10.88, 0.2), Vector3(-1.56, 9.98, 0.18),
        Vector3(-1.56, 10.32, 0.11), Vector3(-0.29, 11.41, 0.12)
    ],
    "rubble": [
        Vector3(6.15, 9.5, 0.15), Vector3(5.88, 9.54, 0.16), Vector3(5.64, 9.47, 0.13),
        Vector3(6.35, 9.53, 0.12)
    ],
    "path": [Vector2(3.91, 12.445), Vector2(3.91, 11.11), Vector2(3.91, 10.36), Vector2(3.12, 10.36), Vector2(3.12, 9.26), Vector2(3.12, 8.92), Vector2(3.11, 8.04), Vector2(3.0, 7.57901), Vector2(3.0, 7.04099), Vector2(3.209, 6.679), Vector2(3.43, 6.4024), Vector2(3.37, 5.5276), Vector2(1.89, 1.64099), Vector2(1.44, 0.84901), Vector2(1.14, 0.0), Vector2(1.14, -0.34), Vector2(1.14, -1.88), Vector2(2.2735, -1.88), Vector2(3.2335, -1.88), Vector2(3.91, -1.88), Vector2(3.91, -3.105), Vector2(3.91, -3.765)],
    "poses": [
        ["D01", "entry", 298, 741],
        ["D02", "kitchen", 114, 27],
        ["D05", "lobby", 503, 504],
        ["D05", "wash", 676, 514],
        ["D06", "day", 378, 678],
        ["D06", "bed2", 577, 768],
        ["D07", "lobby", 526, 412],
        ["D07", "bed1", 607, 220],
        ["D01", "out", 312, 1002],
        ["D02", "out", 114, -144]
    ],
}

## C05 · The clamped chair. Plan 146, condition A57.
const C05 := {
    "id": "C05", "file": "c05_clamped_chair", "kind": "clamped_chair",
    "size": Vector2(7.0, 8.1), "wall": 0.25,
    "origin": Vector3(28.61971545, 0.03, 4.40939265), "yaw": -0.0263367447,
    "rooms": [
        ["entry", 0, 550, 213, 260],
        ["day", 465, 0, 235, 292],
        ["bay", 0, 292, 700, 246],
        ["kitchen", 0, 0, 286, 280],
        ["work", 298, 0, 155, 280],
        ["bed1", 391, 550, 309, 260],
        ["wash", 225, 550, 154, 260]
    ],
    "doors": [
        ["D01", "pair", "N", 21, 810, 176, 25],
        ["D02", "pair", "N", 94, -25, 176, 25],
        ["D03", "open", "N", 0, 538, 200, 12],
        ["D04", "open", "N", 84, 280, 160, 12],
        ["D05", "leaf", "W", 213, 566, 12, 90],
        ["D06", "leaf", "S", 401, 538, 96, 12],
        ["D07", "leaf", "S", 308, 280, 96, 12]
    ],
    "windows": [
        ["W01", "S", 521, 96, 88, 136, "bed1"],
        ["W02", "N", 376, 90, 93, 124, "work"],
        ["W03", "N", 596, 132, 89, 135, "day"],
        ["W04", "E", 415, 118, 89, 135, "bay"],
        ["W05", "S", 258, 56, 158, 64, "wash"],
        ["W06", "W", 138, 110, 100, 124, "kitchen"],
        ["W07", "W", 688, 72, 121, 103, "entry"]
    ],
    "fixtures": [
        ["coat", "entry", "W", 186, 660, 26, 56, "apron and outdoor clothes"],
        ["shower", "wash", "W", 298, 729, 80, 80, ""],
        ["wc", "wash", "W", 311, 649, 67, 40, ""],
        ["basin", "wash", "W", 335, 557, 43, 55, ""],
        ["single", "bed1", "W", 495, 709, 200, 96, "one person"],
        ["night", "bed1", "W", 656, 667, 38, 38, ""],
        ["wardrobe", "bed1", "S", 562, 556, 132, 62, "clothes"],
        ["chest", "bed1", "E", 393, 654, 46, 108, "linen"],
        ["desk", "work", "S", 317, 3, 118, 58, "repair table"],
        ["chair", "work", "N", 354, 67, 44, 44, "desk"],
        ["cupboard", "work", "W", 413, 132, 39, 135, "clamps and hand tools"],
        ["cold", "kitchen", "E", 1, 2, 62, 60, ""],
        ["sink", "kitchen", "E", 1, 62, 62, 60, ""],
        ["worktop", "kitchen", "E", 1, 122, 62, 95, ""],
        ["cooker", "kitchen", "E", 1, 217, 62, 60, ""],
        ["pantry", "kitchen", "W", 246, 99, 39, 78, "food storage"],
        ["dining", "day", "N", 558, 103, 112, 76, "family meals"],
        ["chair", "day", "S", 592, 53, 44, 44, "meal"],
        ["chair", "day", "N", 592, 185, 44, 44, "meal"],
        ["boots", "bay", "E", 2, 365, 34, 80, "boot bench"],
        ["sofa", "bay", "W", 611, 315, 84, 200, "sitting"],
        ["low", "bay", "E", 487, 376, 52, 77, ""]
    ],
    "paving": [
        ["front landing", Rect2(0.04, 8.35, 2.1, 1.85), 0.0],
        ["gate pad", Rect2(2.84, 8.88, 1.32, 1.82), 0.0],
        ["gate turn", Rect2(2.49, 8.88, 0.35, 1.32), 0.0],
        ["upper turn", Rect2(2.14, 8.88, 0.35, 1.32), 0.0],
        ["rear landing", Rect2(0.7, -2.45, 2.24, 2.2), 0.0],
        ["rear return", Rect2(2.94, -2.45, 0.144, 1.32), 0.0],
        ["yard steps", Rect2(3.084, -2.45, 0.32, 1.32), 0.0, 2, Vector2(3.084, -1.79), Vector2(3.404, -1.79), -0.28],
        ["foot turn", Rect2(3.404, -2.45, 1.496, 1.32), -0.28],
        ["rear link", Rect2(3.58, -3.66, 1.32, 1.21), -0.28]
    ],
    "street_run": 1.65, "drain": [Vector2(-0.8, 2.5), Vector2(-0.8, -1.7)],
    "fence": [
        [Vector2(-2.0, 10.0), Vector2(-2.0, -3.0)],
        [Vector2(-2.0, -3.0), Vector2(1.0, -3.0)],
        [Vector2(9.0, 10.0), Vector2(9.0, -3.0)],
        [Vector2(9.0, -3.0), Vector2(6.0, -3.0)]
    ],
    "exposure": [Vector2(-0.25, -0.25), Vector2(7.25, -0.25), Vector2(7.25, 8.35), Vector2(2.3, 8.35), Vector2(2.64, 6.8), Vector2(1.93, 6.2), Vector2(2.54, 5.6), Vector2(-0.25, 5.25)],
    "trunks": [Vector3(5.95, 7.57, 0.12)],
    "growth": [
        Vector3(5.16, 9.58, 0.25), Vector3(4.51, 9.08, 0.3), Vector3(5.67, 9.15, 0.18),
        Vector3(5.25, 9.19, 0.18), Vector3(4.85, 9.2, 0.18), Vector3(5.78, 8.58, 0.22),
        Vector3(6.33, 8.74, 0.31), Vector3(6.06, 9.52, 0.2), Vector3(4.29, 8.58, 0.23),
        Vector3(8.56, 3.8, 0.34), Vector3(8.16, 5.41, 0.34), Vector3(7.58, 3.79, 0.14),
        Vector3(8.42, 4.63, 0.28), Vector3(8.3, 3.45, 0.22), Vector3(8.04, 3.81, 0.18),
        Vector3(7.97, 1.23, 0.22), Vector3(8.13, 0.06, 0.22), Vector3(8.71, -1.01, 0.22),
        Vector3(7.83, -0.79, 0.15), Vector3(8.14, -0.73, 0.12), Vector3(8.64, 0.08, 0.19),
        Vector3(7.88, -1.17, 0.11), Vector3(8.33, 0.42, 0.14), Vector3(8.56, -1.42, 0.21),
        Vector3(7.87, -0.27, 0.2), Vector3(-0.43, 9.31, 0.16), Vector3(-0.77, 9.66, 0.18),
        Vector3(-1.27, 9.8, 0.16)
    ],
    "rubble": [
        Vector3(5.11, 8.66, 0.12), Vector3(4.88, 8.64, 0.15), Vector3(5.37, 8.75, 0.19),
        Vector3(5.04, 8.89, 0.2), Vector3(4.61, 8.66, 0.19)
    ],
    "path": [Vector2(3.5, 10.7), Vector2(3.5, 9.54), Vector2(2.49, 9.54), Vector2(1.09, 9.54), Vector2(1.09, 8.35), Vector2(1.09, 8.1), Vector2(0.62, 5.88345), Vector2(0.62, 5.49655), Vector2(1.02, 4.45), Vector2(1.45, 3.08345), Vector2(1.82, 0.0), Vector2(1.82, -0.25), Vector2(1.82, -1.79), Vector2(3.084, -1.79), Vector2(3.404, -1.79), Vector2(4.24, -1.79), Vector2(4.24, -3.0), Vector2(4.24, -3.66)],
    "poses": [
        ["D01", "entry", 90, 668],
        ["D02", "kitchen", 182, 36],
        ["D05", "entry", 86, 603],
        ["D05", "wash", 268, 672],
        ["D06", "bay", 511, 496],
        ["D06", "bed1", 516, 652],
        ["D07", "bay", 407, 438],
        ["D07", "work", 370, 243],
        ["D01", "out", 109, 911],
        ["D02", "out", 182, -135]
    ],
}

## N04 · The brick dust. Plan 107, condition A48.
const N04 := {
    "id": "N04", "file": "n04_brick_dust", "kind": "brick_dust",
    "size": Vector2(7.37, 8.34), "wall": 0.38,
    "origin": Vector3(-68.17600202, -1.06, -205.03002345), "yaw": -0.1048516155,
    "rooms": [
        ["entry", 0, 614, 333, 220],
        ["hall", 193, 342, 140, 272],
        ["day", 345, 331, 392, 503],
        ["kitchen", 0, 0, 333, 330],
        ["bed1", 345, 0, 392, 319],
        ["wash", 0, 342, 181, 260]
    ],
    "doors": [
        ["D01", "pair", "N", 21, 834, 176, 38],
        ["D02", "pair", "N", 131, -38, 176, 38],
        ["D03", "open", "N", 199, 330, 128, 12],
        ["D04", "leaf", "S", 46, 602, 90, 12],
        ["D05", "leaf", "N", 362, 319, 96, 12],
        ["D06", "open", "E", 333, 353, 12, 122]
    ],
    "windows": [
        ["W01", "N", 490, 132, 88, 136, "bed1"],
        ["W02", "S", 639, 102, 89, 135, "day"],
        ["W03", "S", 440, 102, 89, 135, "day"],
        ["W04", "W", 472, 64, 158, 64, "wash"],
        ["W05", "W", 150, 125, 100, 124, "kitchen"],
        ["W06", "W", 744, 72, 121, 103, "entry"]
    ],
    "fixtures": [
        ["double", "bed1", "W", 533, 85, 200, 150, "two adults"],
        ["wardrobe", "bed1", "E", 346, 4, 62, 140, ""],
        ["night", "bed1", "W", 697, 279, 34, 35, ""],
        ["night", "bed1", "W", 697, 6, 34, 35, ""],
        ["shower", "wash", "E", 0, 342, 80, 80, ""],
        ["basin", "wash", "E", 1, 511, 43, 55, ""],
        ["wc", "wash", "E", 1, 446, 67, 40, ""],
        ["cold", "kitchen", "E", 1, 15, 62, 60, ""],
        ["sink", "kitchen", "E", 1, 75, 62, 60, ""],
        ["worktop", "kitchen", "E", 1, 135, 62, 120, ""],
        ["cooker", "kitchen", "E", 1, 255, 62, 60, ""],
        ["pantry", "kitchen", "W", 293, 99, 39, 78, "pantry"],
        ["coat", "entry", "N", 252, 799, 80, 34, "coat rail over boot bench"],
        ["dining", "day", "N", 551, 443, 112, 76, "family meals"],
        ["chair", "day", "S", 585, 393, 44, 44, "meal"],
        ["chair", "day", "N", 585, 525, 44, 44, "meal"],
        ["sofa", "day", "W", 648, 624, 84, 200, "sitting"],
        ["cupboard", "day", "E", 349, 680, 44, 146, "linen"],
        ["low", "day", "W", 527, 670, 52, 97, ""]
    ],
    "paving": [
        ["front landing", Rect2(0.04, 8.72, 2.1, 1.85), 0.0],
        ["gate pad", Rect2(3.025, 11.62, 1.32, 1.55), -0.29],
        ["gate turn", Rect2(2.5375, 11.62, 0.4875, 1.32), -0.29],
        ["upper turn", Rect2(0.43, 11.62, 1.8075, 1.32), 0.0],
        ["front path", Rect2(0.43, 10.57, 1.32, 1.05), 0.0],
        ["front steps", Rect2(2.2375, 11.62, 0.3, 1.32), -0.29, 2, Vector2(2.5375, 12.28), Vector2(2.2375, 12.28), 0.0],
        ["rear landing", Rect2(1.07, -2.58, 2.24, 2.2), 0.0],
        ["rear return", Rect2(3.31, -2.58, 0.08775, 1.32), 0.0],
        ["yard steps", Rect2(3.39775, -2.58, 0.32, 1.32), 0.0, 2, Vector2(3.39775, -1.92), Vector2(3.71775, -1.92), -0.36],
        ["foot turn", Rect2(3.71775, -2.58, 1.42725, 1.32), -0.36],
        ["rear link", Rect2(3.825, -3.99, 1.32, 1.41), -0.36]
    ],
    "street_run": 1.25, "drain": [Vector2(9.085, 6.67), Vector2(9.085, 2.17)],
    "fence": [
        [Vector2(1.535, 13.17), Vector2(-2.315, 13.17)],
        [Vector2(-2.315, 13.17), Vector2(-2.315, -3.33)],
        [Vector2(-2.315, -3.33), Vector2(1.185, -3.33)],
        [Vector2(5.835, 13.17), Vector2(9.685, 13.17)],
        [Vector2(9.685, 13.17), Vector2(9.685, -3.33)],
        [Vector2(9.685, -3.33), Vector2(6.185, -3.33)]
    ],
    "exposure": [Vector2(-0.38, -0.38), Vector2(7.75, -0.38), Vector2(7.75, 8.72), Vector2(1.33, 8.72), Vector2(1.16, 7.63), Vector2(-0.38, 7.72)],
    "trunks": [Vector3(5.54, 6.17, 0.09), Vector3(6.36, 5.82, 0.09), Vector3(4.68, 7.03, 0.07), Vector3(6.12, 7.41, 0.07)],
    "growth": [
        Vector3(5.91, 9.49, 0.29), Vector3(7.26, 9.68, 0.19), Vector3(5.61, 9.07, 0.18),
        Vector3(5.5, 9.44, 0.26), Vector3(6.29, 9.98, 0.14), Vector3(7.63, 9.46, 0.17),
        Vector3(6.81, 9.74, 0.31), Vector3(6.8, 10.09, 0.14), Vector3(7.41, 9.12, 0.18),
        Vector3(8.32, 4.27, 0.2), Vector3(8.27, 4.78, 0.27), Vector3(8.04, 5.4, 0.16),
        Vector3(8.11, 4.01, 0.25), Vector3(8.46, 5.56, 0.2), Vector3(8.4, -1.42, 0.2),
        Vector3(9.08, -1.18, 0.12), Vector3(7.69, -1.98, 0.21), Vector3(8.63, -1.74, 0.16),
        Vector3(8.01, -1.49, 0.17), Vector3(8.06, -0.46, 0.18), Vector3(9.01, -1.52, 0.1),
        Vector3(8.94, -0.62, 0.2), Vector3(9.43, 0.38, 0.21), Vector3(8.61, -0.11, 0.23),
        Vector3(9.24, -1.28, 0.1), Vector3(9.26, -0.58, 0.23), Vector3(8.93, -1.74, 0.1),
        Vector3(7.32, -0.6, 0.19), Vector3(-1.76, 10.9, 0.11), Vector3(-0.53, 11.3, 0.21),
        Vector3(-1.7, 10.07, 0.2), Vector3(-2.02, 10.88, 0.14), Vector3(-1.17, 11.04, 0.22),
        Vector3(-1.26, 10.68, 0.23), Vector3(-1.15, 11.46, 0.15)
    ],
    "rubble": [
        Vector3(6.41, 8.98, 0.16), Vector3(6.01, 9.0, 0.15), Vector3(7.03, 8.93, 0.12),
        Vector3(6.74, 9.15, 0.25), Vector3(6.34, 9.24, 0.12)
    ],
    "path": [Vector2(3.685, 13.17), Vector2(3.685, 12.28), Vector2(2.5375, 12.28), Vector2(2.2375, 12.28), Vector2(1.09, 12.28), Vector2(1.09, 10.57), Vector2(1.09, 8.72), Vector2(1.09, 8.34), Vector2(1.28, 7.29119), Vector2(1.4488, 6.9988), Vector2(1.74119, 6.83), Vector2(2.09881, 6.77), Vector2(2.3912, 6.6012), Vector2(2.56, 6.30881), Vector2(2.64, 3.3), Vector2(2.3, 1.93881), Vector2(2.19, 0.0), Vector2(2.19, -0.38), Vector2(2.19, -1.92), Vector2(3.39775, -1.92), Vector2(3.71775, -1.92), Vector2(4.485, -1.92), Vector2(4.485, -3.33), Vector2(4.485, -3.99)],
    "poses": [
        ["D01", "entry", 109, 734],
        ["D02", "kitchen", 219, 23],
        ["D04", "entry", 220, 680],
        ["D04", "wash", 134, 555],
        ["D05", "day", 485, 391],
        ["D05", "bed1", 463, 187],
        ["D01", "out", 109, 948],
        ["D02", "out", 219, -148]
    ],
}

const HOUSES := [S04, C05, N04]
