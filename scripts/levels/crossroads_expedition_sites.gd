extends RefCounted
## Local coordinates of dedicated search containers on existing fixtures.
## Dedicated chests are not the decorative stock crates.
const SOURCES := [
    {"id":"store_counter","building":"VillageGeneralStore","name":"Counter supply case","position":Vector3(-3.58,1.0625,-0.38),"size":Vector3(0.47,0.25,0.32),"style":"wood"},
    {"id":"store_stock","building":"VillageGeneralStore","name":"Reserve stock box","position":Vector3(3.65,0,-1.80),"size":Vector3(0.64,0.38,0.42),"style":"wood"},
    {"id":"depot_stock","building":"AgriculturalDepot","name":"Farm supply chest","position":Vector3(-3.6,0,-2.0),"size":Vector3(0.75,0.46,0.48),"style":"wood"},
    {"id":"workshop_tools","building":"MotorRepairWorkshop","name":"Mechanic's tool case","position":Vector3(-4.35,1.01,-0.62),"size":Vector3(0.49,0.27,0.40),"style":"metal"},
    {"id":"equipment_stock","building":"FarmEquipmentShed","name":"Equipment supply chest","position":Vector3(2.55,0,-0.45),"size":Vector3(0.67,0.37,0.44),"style":"metal"},
    {"id":"utility_records","building":"VillageUtilityStation","name":"Sealed records case","position":Vector3(1.98,0,0.55),"size":Vector3(0.55,0.34,0.40),"style":"records"}
]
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
