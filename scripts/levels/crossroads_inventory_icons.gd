extends RefCounted
## Original Northline inventory pictograms. Category fallback covers the
## whole catalog. Rasterization occurs once per shape; no external assets.
const SHAPES := {
    "food": '<path d="M7 4v8m3-8v8m3-8v8M7 9h6m-3 3v8m9-16c-3 3-3 7 0 9v7"/>',
    "medical": '<rect x="4" y="6" width="16" height="14" rx="2"/><path d="M9 6V4h6v2m-3 3v8m-4-4h8"/>',
    "utility": '<path d="m14 5 5-2-2 5 3 3-5 2-8 8-4-4 8-8 2-5z"/>',
    "mechanical": '<path d="M10 3h4l1 3 3 1 3-1 2 4-3 2v2l2 2-2 4-3-1-3 1-1 3h-4l-1-3-3-1-3 1-2-4 3-2v-2l-2-2 2-4 3 1 3-1z"/><circle cx="12" cy="13" r="3"/>',
    "household": '<path d="M3 11 12 3l9 8M5 10v10h14V10M10 20v-7h4v7"/>',
    "valuable": '<path d="m3 9 4-5h10l4 5-9 12zM3 9h18M7 4l5 17 5-17"/>',
    "documents": '<path d="M6 3h8l4 4v14H6zM14 3v5h4M9 11h6m-6 4h6m-6 3h4"/>',
    "clothing": '<path d="m8 4-5 3 2 5 3-1v10h8V11l3 1 2-5-5-3-4 3z"/>',
    "rare": '<rect x="5" y="5" width="14" height="14" rx="2"/><rect x="9" y="9" width="6" height="6"/><path d="M9 2v3m6-3v3M9 19v3m6-3v3M2 9h3m-3 6h3m14-6h3m-3 6h3"/>',
    "objective": '<rect x="4" y="6" width="16" height="14" rx="2"/><path d="M8 6V3h8v3m-8 6 3 3 5-5M7 18h10"/>',
    "tin": '<ellipse cx="12" cy="5" rx="7" ry="2"/><path d="M5 5v14c0 3 14 3 14 0V5M5 9c3 2 11 2 14 0M5 16c3 2 11 2 14 0"/>',
    "bottle": '<path d="M9 3h6v4l3 4v9H6v-9l3-4zM9 6h6M6 12h12M6 17h12"/>',
    "dressing": '<rect x="4" y="8" width="16" height="8" rx="3" transform="rotate(-35 12 12)"/><path d="m9 10 4 5m-2-6 4 5"/>',
    "camera": '<rect x="3" y="7" width="18" height="13" rx="2"/><path d="m7 7 2-3h6l2 3m1 3h1"/><circle cx="12" cy="13" r="4"/>',
    "battery": '<rect x="6" y="5" width="12" height="16" rx="2"/><path d="M9 5V2h6v3m-3 3v5m-2-2h4m-4 6h4"/>',
    "flashlight": '<path d="m8 4 8 0 3 6-4 4v7H9v-7l-4-4zM5 10h14M9 16h6"/>',
    "watch": '<path d="M9 7V3h6v4m-6 10v4h6v-4"/><circle cx="12" cy="12" r="5"/><path d="M12 9v3l2 1"/>',
    "radio": '<rect x="5" y="7" width="14" height="14" rx="2"/><path d="m8 7 5-4m-5 8h8m-8 3h8m-8 3h5"/><circle cx="16" cy="17" r="1"/>',
    "backpack": '<path d="M8 6V4h8v2"/><rect x="5" y="6" width="14" height="15" rx="3"/><rect x="8" y="13" width="8" height="5" rx="1"/>',
    "wire": '<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="4"/><path d="M16 12h5v5"/>',
    "map": '<path d="m3 6 6-3 6 3 6-3v15l-6 3-6-3-6 3zM9 3v15m6-12v15"/>',
    "boots": '<path d="M6 3h8v10l6 3v4H4v-5l2-2zM4 17h16"/>'
}
const ITEM_OVERRIDES := {
    "food_tin": 'tin',
    "canned_beans": 'tin',
    "canned_soup": 'tin',
    "canned_meat": 'tin',
    "water": 'bottle',
    "juice": 'bottle',
    "soda": 'bottle',
    "bandage": 'dressing',
    "gauze": 'dressing',
    "sterile_dressing": 'dressing',
    "camera": 'camera',
    "batteries": 'battery',
    "sealed_power_cell": 'battery',
    "spare_flashlight": 'flashlight',
    "wristwatch": 'watch',
    "pocket_watch": 'watch',
    "portable_radio": 'radio',
    "handheld_receiver": 'radio',
    "spare_backpack": 'backpack',
    "wire_coil": 'wire',
    "copper_wire": 'wire',
    "electrical_wire": 'wire',
    "local_map": 'map',
    "boots": 'boots'
}
static var cache: Dictionary = {}

static func icon_key(id: String,category: String) -> String:
    return str(ITEM_OVERRIDES.get(id,category if SHAPES.has(category) else "household"))

static func svg_for(key: String) -> String:
    if not SHAPES.has(key):
        key = "household"
    return '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24"><g fill="none" stroke="#ffffff" stroke-width="1.55" stroke-linecap="round" stroke-linejoin="round">'+str(SHAPES[key])+'</g></svg>'

static func texture_for(id: String,category: String) -> Texture2D:
    var key := icon_key(id,category)
    if cache.has(key):
        return cache[key] as Texture2D
    var bitmap := Image.new()
    if bitmap.load_svg_from_string(svg_for(key))!=OK:
        return null
    var texture := ImageTexture.create_from_image(bitmap)
    cache[key] = texture
    return texture
