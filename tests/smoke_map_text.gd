extends SceneTree
## --headless --script res://tests/smoke_map_text.gd
## Source-project fixture. Exercise actual pin selection and text drawing without
## loading either world. Report host font fallback separately from bundled coverage.
const Map = preload("res://scripts/verbove/field_map.gd")
const Store = preload("res://scripts/levels/crossroads_progress.gd")
const ROUTES := {"C":["Mill co-op","Mill co-op"],"D":["Police station","Militia"],"J":["Water tower","Tower"]}

class Menu extends "res://scripts/levels/ashfall_startup.gd":
    func _ready() -> void:
        _install_switcher()

class World extends Node3D:
    var land = self
    func ground(_x:float,_z:float) -> float:
        return 0.

class Book extends "res://scripts/verbove/field_map.gd":
    var lines: Array[Dictionary] = []
    func _write(p:Vector2,s:String,n:int,c:Color,width:=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
        # Measure without a width cap. A clipped draw_string reports no error.
        var span := FontFace.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
        var x := roundf(p.x)
        if align==HORIZONTAL_ALIGNMENT_RIGHT: x+=width-span
        if align==HORIZONTAL_ALIGNMENT_CENTER: x+=(width-span)*.5
        lines.append({"text":s,"px":n,"span":span,"cap":width,"x":x,"y":roundf(p.y)})
        super._write(p,s,n,c,width,align)

var failures := {}
var seen := {}
var resized := {}
var pinned := 0
var largest := 0.
var view := SubViewport.new()

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    _run.call_deferred()

func _check(ok:bool,note:String) -> void:
    if not ok and not failures.has(note):
        failures[note]=true
        push_error(note)

func _glyphs(s:String) -> void:
    for ch in s:
        if seen.has(ch): continue
        seen[ch]=true
        _check(Map.FontFace.has_char(ch.unicode_at(0)),"Missing map glyph U+%04X"%ch.unicode_at(0))

func _loading() -> void:
    var label := Label.new()
    view.add_child(label)
    var font := label.get_theme_font("font")
    var px := label.get_theme_font_size("font_size")
    _check(font==Map.FontFace,"Loading and field map fonts differ")
    var source := FileAccess.get_file_as_string("res://scripts/verbove/verbove.gd")
    var pattern := RegEx.create_from_string('LoadingBackground/Status"\\s*\\)\\s*\\.text\\s*=\\s*"([^"]+)"')
    var found := pattern.search(source)
    _check(found!=null,"Cannot identify the Verbove loading title")
    if not found: return
    var title := found.get_string(1)
    _check(" ".join(title.split(" ",false))=="ВЕРБОВЕ / VERBOVE • 1980","Bilingual title changed")
    var line := TextLine.new()
    _check(line.add_string(title,font,px),"Text shaping failed")
    _check(line.get_size().x<=view.size.x,"Loading title exceeds the viewport")
    var ts := TextServerManager.get_primary_interface()
    var fallback := {}
    var count := 0
    for glyph in ts.shaped_text_get_glyphs(line.get_rid()):
        if glyph.start>=7: continue
        count+=1
        var ok:bool = glyph.font_rid.is_valid() and glyph.index>0 and (glyph.flags & TextServer.GRAPHEME_IS_VALID)!=0
        _check(ok,"Missing rendered letter at offset %d"%glyph.start)
        if ok and not font.has_char(title.unicode_at(glyph.start)):
            fallback[title[glyph.start]]=ts.font_get_name(glyph.font_rid)
    _check(count==7,"Incomplete Ukrainian title")
    print("LOADING ",line.get_size()," px, system substitutions ",fallback)

func _selector() -> void:
    # Only the existing selector and its siblings. No scene preparation, audio
    # playback or save operations. _read_selection inspects the current slot.
    var menu := Menu.new()
    var layout := VBoxContainer.new()
    var actions := VBoxContainer.new()
    menu.name="Selector"
    layout.name="Layout"
    actions.name="Actions"
    menu.add_child(layout)
    layout.add_child(actions)
    for key in ["Enter","Load"]:
        var button := Button.new()
        button.name=key
        actions.add_child(button)
    view.add_child(menu)
    var widths := []
    for item in [[true,false,"VERBOVE / 1980"],[false,true,"CROSSROADS / TEST RANGE"],[false,false,"CROSSROADS / CAMPAIGN"]]:
        Store.verbove=item[0]
        Store.lab_selected=item[1]
        menu._read_selection()
        var text := menu.switcher.text
        _glyphs(text)
        _check(" ".join(text.split(" ",false))=="‹ %s › · F2 SWITCH MAP"%item[2],"Wrong selector text for "+item[2])
        var width := menu.switcher.get_minimum_size().x
        _check(width>0. and width<=view.size.x,"Selector outside viewport")
        widths.append(width)
    print("SELECTOR Verbove, range and campaign minimum widths ",widths)
    menu.free()

func _draw(book:Book,expected:="") -> void:
    book.lines.clear()
    book.glass.queue_redraw()
    await process_frame
    _check(not book.lines.is_empty(),"Map draw was not observed")
    var found := false
    for line in book.lines:
        _glyphs(line.text)
        _check(line.cap<0. or line.span<=line.cap,"Clipped %s (%d px in %d)"%[line.text,line.span,line.cap])
        _check(line.x>=0. and line.x+line.span<=view.size.x,"Outside map width "+line.text)
        if expected!="" and line.text==expected and line.cap==220.:
            found=true
            largest=maxf(largest,line.span)
            _check(line.px>=17,"Waypoint below 17 px "+expected)
            if line.px<19:
                resized[expected]="%d at %d px"%[line.span,line.px]
    if expected!="":
        _check(found,"Missing waypoint label "+expected)
        pinned+=1

func _index(book:Book) -> void:
    var keys := {}
    for i in Map.PLACES.size():
        var row:Array=Map.PLACES[i]
        _check(not keys.has(row[0]) and not row[1].is_empty(),"Duplicate or blank landmark "+row[0])
        keys[row[0]]=true
        if ROUTES.has(row[0]):
            _check(row.slice(1)==ROUTES[row[0]],"Wrong destination for "+row[0])
        book.cursor=book._index_row(i).get_center()
        book._hover()
        book._pin()
        _check(book.waypoint==Map.Plan.PLACES[row[2]],"Wrong waypoint for "+row[0])
        await _draw(book,row[1])
        # Check visible ink advances, including the right-aligned distance.
        var name_end := 0.
        var distance_start := INF
        for line in book.lines:
            if line.y!=roundf(book.cursor.y+5.): continue
            if line.text==row[1]: name_end=line.x+line.span
            if line.text==book._distance(book.waypoint): distance_start=line.x
        _check(name_end>0. and distance_start<INF and name_end<distance_start,"Index name and distance conflict "+row[1])
    _check(keys.has_all(ROUTES.keys()),"Walkthrough landmarks missing")
    book.hover=-1

func _pins(book:Book) -> void:
    for plot in book.plots:
        book.hovered_plot=plot.id
        book._pin()
        _check(book.waypoint.is_equal_approx(plot.gate),"House gate mismatch "+plot.id)
        await _draw(book,plot.id+"  /  "+Map.Plan.PARCELS[plot.id].title)
    book.hovered_plot=""
    for site:Dictionary in Map.Farmsteads.SITES:
        book.hovered_building=site
        book._pin()
        _check(book.waypoint.is_equal_approx(Map.Farmsteads.threshold(site)),"Building threshold mismatch "+site.title)
        await _draw(book,site.title)
    book.hovered_building={}
    book.controller=true
    for farm:Dictionary in Map.Roads.Fields.farms:
        book.hovered_field=farm
        book.cursor=book.frame.get_rect().get_center()
        book.centre=farm.origin
        for gate in [true,false]:
            book.at_gate=gate
            book._pin()
            _check(book.waypoint.is_equal_approx(farm.gate if gate else farm.origin),"Field target mismatch "+farm.name)
            await _draw(book,"%02d  /  %s"%[farm.number,farm.name])

func _run() -> void:
    create_timer(30.).timeout.connect(func(): push_error("Map text timed out"); quit(2))
    view.size=Vector2i(1280,720)
    view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    root.add_child(view)
    _loading()
    _selector()
    var world := World.new()
    view.add_child(world)
    for key in ["FieldExpedition","Player"]:
        var child := Node3D.new()
        child.name=key
        world.add_child(child)
    var book := Book.new()
    world.add_child(book)
    book.opened=true
    book.show()
    book.frame.hide() # Only the glass overlay is under test.
    Map.Roads.Fields.initialize()
    _check(book.plots.size()==60 and Map.Roads.Fields.farms.size()==40,"Unexpected survey totals")
    _check(book._distance(Vector2(999,0))=="999 m" and book._distance(Vector2(1000,0))=="1.00 km","Distance unit boundary")
    await _draw(book)
    await _index(book)
    await _pins(book)
    print("PINS ",pinned," draws, widest ",largest," / 220 px, resized ",resized)
    print("MAP TEXT ",seen.size()," distinct glyphs, ",failures.size()," errors")
    view.free()
    quit(0 if failures.is_empty() else 1)
