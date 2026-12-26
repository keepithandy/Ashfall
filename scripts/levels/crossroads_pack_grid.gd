extends RefCounted
## One layout per pack view. Only the ledger owns items, weight and capacity.
## Keep this instance when the view closes. Sync the unfiltered ledger on reopen.

const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const COLS := 8
const ROWS := 6
const CELLS := COLS * ROWS

# (id, stack) identifies a visual stack across quantity changes and sorting.
# The UI reads entries and changes placement through move() or rotate().
var entries: Array[Dictionary] = []
var _pages: Array[PackedInt32Array] = []

static func footprint(id: String) -> Vector2i:
    match id:
        "canned_beans", "juice", "water", "pickled_cucumbers", "spare_flashlight":
            return Vector2i(1, 2)
        "canned_meat", "instant_noodles", "smoked_sprats":
            return Vector2i(2, 1)
        "buckwheat":
            return Vector2i(2, 2)
        _:
            return Vector2i.ONE

static func _limit(id: String) -> int:
    var item: Dictionary = STATE.ITEMS.get(id, {})
    return maxi(1, int(item.get("stack_limit", 1)))

func sync(items: Dictionary) -> void:
    # Reserve surviving cells before placing any new arrivals. A change to one
    # stack never displaces another, even when the ledger's key order changes.
    var retained: Array[Dictionary] = []
    var next_stack := {}
    _pages.clear()
    for entry in entries:
        var limit := _limit(entry.id)
        var remaining: int = int(items.get(entry.id, 0)) - entry.stack * limit
        if remaining <= 0:
            continue
        entry.count = mini(remaining, limit)
        next_stack[entry.id] = entry.stack + 1
        _stamp(entry, retained.size())
        retained.append(entry)
    entries = retained
    _remove_empty_pages()

    var cursors := {}
    for id in items:
        var limit := _limit(id)
        var stack := int(next_stack.get(id, 0))
        var remaining := int(items[id]) - stack * limit
        while remaining > 0:
            var amount := mini(remaining, limit)
            entries.append({"id": id, "stack": stack, "count": amount,
                "size": footprint(id), "rotated": false})
            _place(entries.size() - 1, cursors)
            remaining -= amount
            stack += 1

func page_count() -> int:
    return maxi(1, _pages.size())

func index_of(id: String, stack: int = 0) -> int:
    for i in entries.size():
        if entries[i].id == id and entries[i].stack == stack:
            return i
    return -1

func at_cell(cell: Vector2i, page: int = 0) -> int:
    if page < 0 or page >= _pages.size() or cell.x < 0 or cell.y < 0 or cell.x >= COLS or cell.y >= ROWS:
        return -1
    return _pages[page][cell.y * COLS + cell.x]

func can_move(index: int, pos: Vector2i, page: int = -1, turn: bool = false) -> bool:
    if index < 0 or index >= entries.size() or page < -1 or page >= _pages.size():
        return false
    var entry := entries[index]
    var dims: Vector2i = entry.size
    if turn:
        dims = Vector2i(dims.y, dims.x)
    return _fits(pos, dims, entry.page if page == -1 else page, index)

# A single pickup will join the last partial stack or create the next one.
# Preview the resulting footprint without reserving cells or changing stock.
func incoming_stack(id: String) -> int:
    var stack := 0
    for entry in entries:
        if entry.id == id and entry.count >= _limit(id):
            stack += 1
    return stack

func can_receive(id: String, pos: Vector2i, page: int, turned: bool) -> bool:
    if not STATE.ITEMS.has(id) or page < 0 or page >= page_count():
        return false
    var dims := footprint(id)
    if turned:
        dims = Vector2i(dims.y, dims.x)
    return _fits(pos, dims, page, index_of(id, incoming_stack(id)))

func move(index: int, pos: Vector2i, page: int = -1, turn: bool = false) -> bool:
    if not can_move(index, pos, page, turn):
        return false
    var entry := entries[index]
    var previous_page: int = entry.page
    _stamp(entry, -1)
    entry.pos = pos
    if page != -1:
        entry.page = page
    if turn:
        entry.size = Vector2i(entry.size.y, entry.size.x)
        entry.rotated = not entry.rotated
    _stamp(entry, index)
    if entry.page != previous_page:
        _remove_empty_pages()
    return true

func rotate(index: int) -> bool:
    return index >= 0 and index < entries.size() and move(index, entries[index].pos, -1, true)

func repack(mode: int) -> void:
    # Use the same order, including objective priority and tie breaks, as the
    # field list. Preserve a fallback position for any unregistered samples.
    var ids := {}
    for entry in entries:
        ids[entry.id] = 1
    var rank := {}
    for id in STATE.ordered_items(ids, mode):
        rank[id] = rank.size()
    for id in ids:
        if not rank.has(id):
            rank[id] = rank.size()
    entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return a.stack < b.stack if a.id == b.id else rank[a.id] < rank[b.id]
    )
    _pages.clear()
    var cursors := {}
    for i in entries.size():
        _place(i, cursors)

func _fits(pos: Vector2i, dims: Vector2i, page: int, ignore: int) -> bool:
    if pos.x < 0 or pos.y < 0 or pos.x + dims.x > COLS or pos.y + dims.y > ROWS:
        return false
    for y in dims.y:
        for x in dims.x:
            var owner := at_cell(pos + Vector2i(x, y), page)
            if owner != -1 and owner != ignore:
                return false
    return true

func _stamp(entry: Dictionary, index: int) -> void:
    while _pages.size() <= entry.page:
        var cells := PackedInt32Array()
        cells.resize(CELLS)
        cells.fill(-1)
        _pages.append(cells)
    var page: PackedInt32Array = _pages[entry.page]
    var pos: Vector2i = entry.pos
    var dims: Vector2i = entry.size
    for y in dims.y:
        for x in dims.x:
            page[(pos.y + y) * COLS + pos.x + x] = index

func _place(index: int, cursors: Dictionary) -> void:
    # Row-major first fit. During a packing pass cells only fill up, so a
    # rejected spot never needs checking twice for the same footprint.
    var entry := entries[index]
    var dims: Vector2i = entry.size
    var cursor := int(cursors.get(dims, 0))
    while true:
        var page := floori(float(cursor) / CELLS)
        var pos := Vector2i(cursor % COLS, floori(float(cursor % CELLS) / COLS))
        cursor += 1
        if _fits(pos, dims, page, -1):
            entry.page = page
            entry.pos = pos
            _stamp(entry, index)
            cursors[dims] = cursor
            return

func _remove_empty_pages() -> void:
    # Removing the final stack on a sheet should not strand a blank page in
    # front of the remaining pack. No occupied sheet is rearranged.
    var next := 0
    for source in _pages.size():
        var page := _pages[source]
        if page.count(-1) == CELLS:
            continue
        if next != source:
            for index in page:
                if index != -1:
                    entries[index].page = next
            _pages[next] = page
        next += 1
    _pages.resize(next)
