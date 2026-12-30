extends RefCounted
## No freestanding search props on vacant plots. Active loot sites are
## discovered from the furniture installed in the current map.
const SOURCES: Array = []
# Existing residential furniture, keyed by stable ray-interaction IDs.
const RESIDENTIAL_KINDS: Dictionary = {}
const LEGACY_RESIDENTIAL_KINDS := {
    "cabinet_SouthWhiteYard":"kitchen_cabinet",
    "cabinet_BlueSillSouth":"kitchen_cabinet",
    "cabinet_LonghouseNorthGarden":"toolbox",
    "cabinet_OchreOrchard":"bedroom_drawer",
    "cabinet_BrickAndLeanTo":"garage_storage",
    "cabinet_GreenWellsYard":"bathroom_cabinet",
    "cabinet_WornWhiteHouse":"bathroom_cabinet",
    "cabinet_BluePorchNorth":"kitchen_cabinet",
    "cabinet_OchreCollapsedFence":"bedroom_drawer",
    "cabinet_TheOldBrick":"garage_storage",
    "cabinet_LastGreenCottage":"kitchen_cabinet",
    "cabinet_NorthernWhiteResidence":"toolbox"
}
const SHED_KINDS: Dictionary = {}
const LEGACY_SHED_KINDS := {
    "shed_GardenToolShelter":"outdoor_storage",
    "shed_WoodcuttersStore":"toolbox",
    "shed_NorthernGardenStore":"garage_storage"
}
const BOARD_Z := 169.0
const BOARD_OFFSET := 6.8
const INTERACT_DISTANCE := 2.7
const EXTRACT_SECONDS := 3.0
