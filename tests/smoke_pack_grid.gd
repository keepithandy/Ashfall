extends SceneTree
## Run headlessly with --script "res://tests/smoke_pack_grid.gd".
## The grid is a transient view. Only expedition actions may change the ledger.
const GRID = preload("res://scripts/levels/crossroads_pack_grid.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")

var failures: Array[String] = []

func _initialize() -> void:
    _run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures.append(message)

# Rebuild an independent occupancy map and compare every cell, including gaps.
func _audit(grid: GRID, items: Dictionary, label: String) -> void:
    var owners := {}
    var totals := {}
    for index in grid.entries.size():
        var entry := grid.entries[index]
        var id: String = entry.id
        var stack: int = entry.stack
        var limit := int(STATE.ITEMS[id].stack_limit)
        var count := int(items.get(id, 0)) - stack * limit
        check(stack >= 0 and grid.index_of(id, stack) == index, label + " lost stack identity for " + id)
        check(count > 0 and entry.count == mini(count, limit), label + " incorrect stack quantity for " + id)
        totals[id] = int(totals.get(id, 0)) + entry.count
        var dims := GRID.footprint(id)
        if entry.rotated:
            dims = Vector2i(dims.y, dims.x)
        check(entry["size"] == dims, label + " inconsistent orientation for " + id)
        var pos: Vector2i = entry.pos
        for y in dims.y:
            for x in dims.x:
                var key := Vector3i(pos.x + x, pos.y + y, entry.page)
                check(not owners.has(key), label + " overlapping stacks at " + str(key))
                check(grid.at_cell(Vector2i(key.x, key.y), key.z) == index, label + " untracked cell " + str(key))
                owners[key] = index
    check(totals == items, label + " quantities differ from source")
    for page in grid.page_count():
        var used := 0
        for y in GRID.ROWS:
            for x in GRID.COLS:
                var owner := grid.at_cell(Vector2i(x, y), page)
                check(owner == owners.get(Vector3i(x, y, page), -1), label + " stale occupancy on page " + str(page))
                if owner >= 0:
                    used += 1
        check(used > 0 or items.is_empty(), label + " empty page left in pack")

func _ledger() -> void:
    var run := STATE.new()
    check(run.begin() and run.inspect("store_counter") and run.take_many("store_counter", "water", 2), "Water pickup failed")
    check(run.inspect("utility_records") and run.take("utility_records", STATE.OBJECTIVE), "Records pickup failed")
    var before := run.pack.duplicate(true)
    var stock := run.remaining.hash()
    var accounting := run.accounting_snapshot()
    var grams := run.weight_g()
    var grid := GRID.new()
    grid.sync(run.pack)
    var bottle := grid.index_of("water")
    check(grid.move(bottle, Vector2i(2, 2)) and grid.rotate(bottle), "Could not rotate a bottle on a clear row")
    grid.repack(2)
    _audit(grid, before, "ledger")
    check(run.pack == before and run.pack.hash() == before.hash() and run.remaining.hash() == stock, "Grid mutated the pack or source stock")
    check(run.weight_g() == grams and run.accounting_snapshot() == accounting, "Grid changed weight or accounting")
    check(run.extract() and run.recovered == before, "Grid changed extraction contents")
    grid.sync(run.pack)
    check(grid.entries.is_empty() and grid.page_count() == 1, "Empty pack must show one blank page")
    _audit(grid, {}, "after extraction")

func _placement() -> void:
    var grid := GRID.new()
    check(GRID.footprint("canned_beans") == Vector2i(1, 2) and GRID.footprint("smoked_sprats") == Vector2i(2, 1), "Vertical and horizontal tin shapes changed")
    check(GRID.footprint("buckwheat") == Vector2i(2, 2) and GRID.footprint("bandage") == Vector2i.ONE, "Pouch or dressing shape changed")
    var items := {"canned_beans":14, "canned_meat":1}
    grid.sync(items)
    _audit(grid, items, "split stack")
    var i := grid.index_of("canned_beans")
    check(grid.entries.size() == 4 and grid.index_of("canned_beans", 3) == -1, "Expected three bean stacks and one meat tin")
    check(grid.at_cell(Vector2i(0, 1)) == i and grid.at_cell(Vector2i(1, 0)) == grid.index_of("canned_beans", 1), "Expected adjacent upright stacks")
    var before := grid.entries.duplicate(true)
    check(not grid.can_move(i, Vector2i(1, 0)) and not grid.move(i, Vector2i(1, 0)), "Overlapping drop accepted")
    check(not grid.rotate(i), "Rotation through a neighboring stack accepted")
    check(not grid.move(i, Vector2i(-1, 0)) and not grid.move(i, Vector2i.ZERO, 1), "Invalid destination accepted")
    check(not grid.move(-1, Vector2i.ZERO) and not grid.rotate(grid.entries.size()), "Invalid stack index accepted")
    check(grid.entries == before, "Rejected edit changed placement")
    _audit(grid, items, "rejected edits")
    var corner := Vector2i(GRID.COLS - 1, GRID.ROWS - 1)
    check(grid.move(i, corner - Vector2i.DOWN), "Right-edge placement failed")
    check(not grid.rotate(i), "Rotation past the right edge accepted")
    var target := corner - Vector2i.RIGHT
    before = grid.entries.duplicate(true)
    check(grid.can_move(i, target, -1, true) and grid.entries == before, "Drop preview was rejected or mutated placement")
    check(grid.move(i, target, -1, true), "Atomic rotation over the stack's own cells failed")
    _audit(grid, items, "rotated drop")
    before = grid.entries.duplicate(true)
    grid.sync({"canned_meat":1, "canned_beans":14})
    check(grid.entries == before, "Changing source key order moved a stack")
    var changed := {"water":1, "canned_beans":7}
    grid.sync(changed)
    _audit(grid, changed, "new pickup and partial use")
    check(grid.index_of("canned_beans", 2) == -1 and grid.index_of("canned_meat") == -1, "Retired stacks survived sync")
    check(grid.at_cell(corner) == grid.index_of("canned_beans") and grid.at_cell(target) == grid.at_cell(corner), "Sync lost manual placement or rotation")

func _overflow() -> void:
    # Stress presentation capacity independently of the field's weight limit.
    var grid := GRID.new()
    var limit := int(STATE.ITEMS.wristwatch.stack_limit)
    var items := {"wristwatch":GRID.CELLS * limit, "bandage":1}
    grid.sync(items)
    var extra := grid.index_of("bandage")
    check(grid.page_count() == 2 and grid.at_cell(Vector2i.ZERO, 1) == extra, "Stack after full page did not spill onto page two")
    check(not grid.move(extra, Vector2i.ZERO, 0), "Cross-page overlap accepted")
    items.wristwatch -= limit
    grid.sync(items)
    _audit(grid, items, "sparse pages")
    check(grid.move(grid.index_of("bandage"), Vector2i(GRID.COLS - 1, GRID.ROWS - 1), 0), "Could not fill vacancy on page one")
    check(grid.page_count() == 1, "Empty trailing page survived move")
    items.wristwatch += limit
    grid.sync(items)
    check(grid.at_cell(Vector2i.ZERO, 1) == grid.index_of("wristwatch", GRID.CELLS - 1), "New stack displaced an existing stack")
    grid.sync({})
    grid.sync(items)
    grid.sync({"bandage":1})
    check(grid.page_count() == 1 and grid.at_cell(Vector2i.ZERO) == 0, "Empty leading page survived sync")

func _sort_catalog() -> void:
    var grid := GRID.new()
    grid.sync({"water":1})
    check(grid.rotate(0), "Initial orientation failed")
    var items := {}
    for id in STATE.ITEMS:
        items[id] = 1 if id == STATE.OBJECTIVE else int(STATE.ITEMS[id].stack_limit) + 1
    var original_hash := items.hash()
    grid.sync(items)
    for mode in STATE.INVENTORY_SORTS.size():
        var label: String = STATE.INVENTORY_SORTS[mode]
        grid.repack(mode)
        _audit(grid, items, label)
        var rank := 0
        for id in STATE.ordered_items(items, mode):
            for stack in (1 if id == STATE.OBJECTIVE else 2):
                check(grid.index_of(id, stack) == rank, label + " order diverged for " + id)
                rank += 1
        check(grid.index_of(STATE.OBJECTIVE) == 0, label + " displaced the objective")
        check(grid.entries[grid.index_of("water")].rotated, label + " lost orientation")
        var packed := grid.entries.duplicate(true)
        grid.sync(items)
        check(grid.entries == packed, label + " changed on refresh")
        grid.repack(mode)
        check(grid.entries == packed and items.hash() == original_hash, label + " unstable packing or input mutation")

func _incoming() -> void:
    var grid := GRID.new()
    var edge := Vector2i(GRID.COLS - 2, GRID.ROWS - 1)
    check(grid.can_receive("canned_beans", edge, 0, true), "Cannot take a rotated tin into an empty pack")
    check(not grid.can_receive("canned_beans", edge, 0, false), "Upright pickup crosses the bottom of the grid")
    check(not grid.can_receive("canned_beans", edge, 1, true), "Pickup accepted a missing page")
    grid.sync({"canned_beans":1,"bandage":1})
    var before := grid.entries.duplicate(true)
    check(grid.incoming_stack("canned_beans") == 0 and grid.can_receive("canned_beans", Vector2i.ZERO, 0, false),
        "Pickup cannot join a partial stack")
    check(not grid.can_receive("canned_beans", Vector2i.ZERO, 0, true), "Rotation covered another item")
    check(not grid.can_receive("water", Vector2i.ZERO, 0, false), "Pickup covered the tin")
    check(grid.entries == before, "Preview changed a stack")
    grid.sync({"canned_beans":int(STATE.ITEMS.canned_beans.stack_limit)})
    check(grid.incoming_stack("canned_beans") == 1 and not grid.can_receive("canned_beans", Vector2i.ZERO, 0, false),
        "Pickup overwrote a full stack")

func _run() -> void:
    _ledger()
    _incoming()
    _placement()
    _overflow()
    _sort_catalog()
    for message in failures.slice(0, 12):
        push_error(message)
    print("ASHFALL_PACK_GRID: ", "PASS" if failures.is_empty() else "FAIL", " items=", STATE.ITEMS.size(), " failures=", failures.size())
    quit(0 if failures.is_empty() else 1)
