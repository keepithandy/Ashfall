extends CanvasLayer
## Unfold a paper survey in the field. The navigation pin only lives for this
## play session. No change to the save schema or expedition recovery state.
const Chart=preload("res://scripts/verbove/chart.gd")
const Roads=preload("res://scripts/terrain/verbove_streets.gd")
const Plan=Roads.Plan
const Farmsteads=Chart.Farmsteads
const FontFace=preload("res://assets/ui/fonts/BarlowSemiCondensed-Medium.tres")
const PLACES:=[
    ["A","St Michael’s church","Church"],["B","Market grocery","Market"],
    ["C","Mill co-op","Mill co-op"],["D","Police station","Militia"],
    ["E","Farm depot","Depot"],["F","Repair shop","Repair"],
    ["G","Substation","Substation"],["H","Machinery shed","Machinery"],
    ["J","Water tower","Tower"],["K","Threshing barn","Winnowing barn"],["L","Dairy","Dairy"]]
const EXTENT:=Vector2(700.,750.)
const IVORY:=Color("e4deca")
const AMBER:=Color("dcad69")
const SILVER:=Color("a5aca0")
const HAIR:=Color("46524a")
const DARK:=Color("131d1b")
const RED:=Color("ac472e")
const TOP:=78.
const SIDE:=283.
const LEFT:=28.
const FOOT:=69.
const MIN_ZOOM:=1.
const MAX_ZOOM:=10.
const DESTINATION_WIDTH:=220.
var opened:=false
var zoom:=1.83
var centre:=Vector2(0.,16.)
var cursor:=Vector2.ZERO
var previous_mouse: Input.MouseMode
var hidden_layers: Array[CanvasLayer]=[]
var waypoint:=Vector2.INF
var destination:="Field marker"
var destination_size:=19
var hover:=-1
var hovered_plot:=""
var hovered_field:Dictionary={}
var hovered_building:Dictionary={}
var at_gate:=false
const CROP_LABELS:=["Grain","Hay meadow","Old furrows","Orchard"]
var dragging:=false
var moved:=false
var started:=Vector2.ZERO
var origin:=Vector2.ZERO
var controller:=false
var new_sheet:=true
var chart:=Chart.new()
var canvas:=Control.new()
var frame:=Control.new()
var glass:=Control.new()
var key:=KEY_M
var refresh:=0.
var route_hints:=true
var plots: Array[Dictionary]=[]
@onready var field=$"../FieldExpedition"
@onready var player=$"../Player"

func _ready() -> void:
    layer=92
    for i in Plan.BUILD_PLOTS.size():
        var lot: Dictionary=Plan.BUILD_PLOTS[i].duplicate()
        var home: Dictionary=Plan.HOMES[i]
        assert(lot.id==home.name)
        lot.gate=lot.at+Vector2(sin(home.yaw),cos(home.yaw))*home.gate_v
        lot.at=Vector2(home.x,home.z)
        plots.append(lot)
    process_mode=Node.PROCESS_MODE_ALWAYS
    for c: Control in [canvas,frame,chart,glass]:
        c.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(canvas)
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.add_child(frame)
    frame.clip_contents=true
    frame.add_child(chart)
    chart.book=self
    canvas.add_child(glass)
    glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.resized.connect(_layout)
    canvas.draw.connect(_background)
    glass.draw.connect(_draw_glass)
    _layout()
    hide()
    set_process(false)

func _layout() -> void:
    frame.position=Vector2(LEFT,TOP)
    frame.size=Vector2(maxf(480.,canvas.size.x-SIDE-LEFT-26.),maxf(508.,canvas.size.y-TOP-FOOT))
    chart.size=frame.size
    _limit()
    queue_redraw()

func _allowed() -> bool:
    return get_parent().has_meta("play_ready") and field.difficulty!="blackout" and field.ready_for_play and field.open_view.is_empty() \
        and not player.controls_locked and not get_tree().paused and not is_instance_valid(field.settings_overlay) \
        and not player.climbing

func toggle() -> void:
    if opened:
        get_tree().paused=false
        opened=false
        dragging=false
        player.controls_locked=false
        for ui in hidden_layers:
            if is_instance_valid(ui): ui.show()
        hidden_layers.clear()
        Input.mouse_mode=previous_mouse
        frame.hide()
        visible=waypoint.is_finite()
        set_process(visible)
    else:
        if not _allowed():return
        opened=true
        previous_mouse=Input.mouse_mode
        player.controls_locked=true
        get_tree().paused=true
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
        for ui in [field.ui,field.field_overlay]:
            if is_instance_valid(ui) and ui.visible:
                ui.hide()
                hidden_layers.append(ui)
        if new_sheet:
            new_sheet=false
            if absf(here().x)>454. or absf(here().y)>329.:centre=here()
        cursor=frame.get_rect().get_center() if controller else canvas.get_local_mouse_position()
        show()
        frame.show()
        set_process(true)
        _layout()
        _hover()
    queue_redraw()

func _exit_tree() -> void:
    if opened and get_tree(): get_tree().paused=false

func queue_redraw() -> void:
    for layer_control: Control in [canvas,chart,glass]: layer_control.queue_redraw()

func here() -> Vector2:
    return Vector2(player.global_position.x,player.global_position.z)

func scale_factor() -> float:
    return minf(frame.size.x/1400.,frame.size.y/1500.)*zoom

func projected(p: Vector2) -> Vector2:
    return frame.size*.5+(p-centre)*scale_factor()

func on_ground(p: Vector2) -> Vector2:
    return centre+(p-frame.get_rect().get_center())/scale_factor()

func _limit() -> void:
    var limit: Vector2=(EXTENT-frame.size*.48/maxf(.01,scale_factor())).max(Vector2.ZERO)
    centre=centre.clamp(-limit,limit)

func _zoom(factor: float,p: Vector2) -> void:
    var before:=on_ground(p)
    zoom=clampf(zoom*factor,MIN_ZOOM,MAX_ZOOM)
    centre+=before-on_ground(p)
    _limit()
    _hover()
    queue_redraw()

func _index_row(i: int) -> Rect2:
    var step: float=(frame.size.y-133.)/PLACES.size()
    return Rect2(canvas.size.x-SIDE+15.,TOP+43.+i*step,SIDE-53.,step)

func _hover() -> void:
    var old:=hover
    var prior:int=hovered_field.get("number",0)
    var old_site:=hovered_building
    hovered_building={}
    var near_gate:=at_gate
    hovered_field={}
    at_gate=false
    hover=-1
    hovered_plot=""
    if not dragging:
        if not controller:
            for i in PLACES.size():
                if _index_row(i).has_point(cursor): hover=i
        if frame.get_rect().has_point(cursor):
            var point:=cursor-frame.position
            var nearest:=13.
            for i in PLACES.size():
                var d:=point.distance_to(projected(Plan.PLACES[PLACES[i][2]]))
                if d<nearest:
                    hover=i
                    nearest=d
            if hover<0:
                for lot: Dictionary in plots:
                    var d:=point.distance_to(projected(lot.at))
                    if d<nearest and d<maxf(4.,scale_factor()*6.):
                        nearest=d
                        hovered_plot=lot.id
                if hovered_plot.is_empty():
                    var p:=on_ground(cursor)
                    for site:Dictionary in Farmsteads.SITES:
                        var local:Vector2=(p-site.at).rotated(deg_to_rad(site.angle))
                        var half:Vector2=(site.span*.5).max(Vector2.ONE*3.5/scale_factor())
                        if absf(local.x)<half.x and absf(local.y)<half.y:
                            hovered_building=site
                            break
                if hovered_plot.is_empty() and hovered_building.is_empty():
                    hovered_field=Roads.Fields.owner_at(on_ground(cursor))
                    if zoom>2.54 and route_hints:
                        for farm:Dictionary in Roads.Fields.farms:
                            if projected(farm.gate).distance_to(point)<=7.:
                                hovered_field=farm
                                at_gate=true
                                break
    if old_site!=hovered_building or old!=hover or prior!=hovered_field.get("number",0) or near_gate!=at_gate:
        chart.queue_redraw()
    glass.queue_redraw()

func mark(p: Vector2,label:="Field marker") -> void:
    waypoint=p.clamp(-Vector2(688.,733.),Vector2(688.,733.)) if p.is_finite() else Vector2.INF
    destination=label
    # Fit longer house names once per pin. Keep the field index size as a floor.
    destination_size=19
    while destination_size>17 and FontFace.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,destination_size).x>DESTINATION_WIDTH:
        destination_size-=1
    queue_redraw()

func _pin() -> void:
    if hover>=0:
        var row: Array=PLACES[hover]
        mark(Plan.PLACES[row[2]],row[1])
        if not frame.get_rect().has_point(cursor):
            centre=waypoint
            zoom=maxf(zoom,2.76)
            _limit()
    elif hovered_plot!="":
        for lot: Dictionary in plots:
            if lot.id==hovered_plot:
                mark(lot.gate,hovered_plot+"  /  "+Plan.PARCELS[hovered_plot].title)
                return
    elif not hovered_building.is_empty():
        mark(Farmsteads.threshold(hovered_building),hovered_building.title)
    elif not hovered_field.is_empty():
        var title:="%02d  /  %s"%[hovered_field.number,hovered_field.name]
        mark(hovered_field.gate if at_gate else on_ground(cursor),title)
    elif frame.get_rect().has_point(cursor):
        var p:=on_ground(cursor)
        if p.abs().x<=EXTENT.x and p.abs().y<=EXTENT.y: mark(p)
    elif Rect2(canvas.size.x-SIDE+14.,frame.get_rect().end.y-68.,SIDE-52.,67.).has_point(cursor):
        mark(Vector2.INF)
    elif cursor.y<TOP and cursor.x>canvas.size.x-152.:
        toggle()

func _input(event: InputEvent) -> void:
    if not opened and not (event is InputEventKey or event is InputEventJoypadButton): return
    if not opened and not _allowed(): return
    if event is InputEventKey and event.pressed and not event.echo:
        if (event.keycode==key or event.physical_keycode==key) and (opened or event.ctrl_pressed or key not in field.options.bindings.values()):
            controller=false
            toggle()
            get_viewport().set_input_as_handled()
            return
    if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_DPAD_RIGHT and event.pressed:
        if opened or (field.options.gamepad and event.button_index not in field.options.pad_bindings.values()):
            controller=true
            toggle()
            get_viewport().set_input_as_handled()
            return
    if not opened:return
    get_viewport().set_input_as_handled()
    if event is InputEventMouseMotion:
        controller=false
        cursor=event.position
        if dragging and (moved or cursor.distance_to(started)>3.):
            moved=true
            centre=origin-(cursor-started)/scale_factor()
            _limit()
            chart.queue_redraw()
        _hover()
    elif event is InputEventMouseButton:
        _mouse(event)
    elif event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_ESCAPE:toggle()
            KEY_PLUS,KEY_EQUAL,KEY_KP_ADD:_zoom(1.28,frame.get_rect().get_center())
            KEY_MINUS,KEY_KP_SUBTRACT:_zoom(1./1.28,frame.get_rect().get_center())
            KEY_HOME:_locate()
            KEY_0:
                centre=Vector2.ZERO
                zoom=MIN_ZOOM
                _hover()
                queue_redraw()
            KEY_DELETE,KEY_BACKSPACE:mark(Vector2.INF)
            KEY_ENTER,KEY_KP_ENTER:
                cursor=frame.get_rect().get_center()
                controller=true
                _hover()
                _pin()
            KEY_L:
                route_hints=not route_hints
                _hover()
                queue_redraw()
    elif event is InputEventJoypadButton and event.pressed:
        controller=true
        cursor=frame.get_rect().get_center()
        _hover()
        match event.button_index:
            JOY_BUTTON_B,JOY_BUTTON_START:toggle()
            JOY_BUTTON_A:_pin()
            JOY_BUTTON_X:mark(Vector2.INF)
            JOY_BUTTON_Y:_locate()
            JOY_BUTTON_LEFT_SHOULDER:_zoom(1./1.28,cursor)
            JOY_BUTTON_RIGHT_SHOULDER:_zoom(1.28,cursor)

func _locate() -> void:
    zoom=maxf(zoom,3.)
    centre=here()
    _limit()
    _hover()
    queue_redraw()

func _mouse(event: InputEventMouseButton) -> void:
    cursor=event.position
    controller=false
    match event.button_index:
        MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
            if event.pressed and frame.get_rect().has_point(cursor):
                _zoom(1.237 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.237,cursor)
        MOUSE_BUTTON_RIGHT:
            if event.pressed:
                dragging=false
                mark(Vector2.INF)
                _hover()
        MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE:
            if event.pressed:
                _hover()
                started=cursor
                origin=centre
                moved=false
                dragging=frame.get_rect().has_point(cursor)
                if not dragging and event.button_index==MOUSE_BUTTON_LEFT: _pin()
            elif dragging:
                dragging=false
                _hover()
                if not moved and event.button_index==MOUSE_BUTTON_LEFT:_pin()

func _process(delta: float) -> void:
    if not opened:
        refresh-=delta
        if refresh<=0. or not _allowed():
            refresh=.047
            glass.queue_redraw()
        return
    var motion:=Vector2(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT)),
        float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP)))
    if field.options.gamepad:
        for device: int in Input.get_connected_joypads():
            var axis:=Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X),Input.get_joy_axis(device,JOY_AXIS_LEFT_Y))
            if axis.length()>.23: motion+=axis
    if motion.length()>.15:
        controller=true
        centre+=motion.limit_length()*delta*442./scale_factor()
        cursor=frame.get_rect().get_center()
        _limit()
        _hover()
        queue_redraw()


func _write(p:Vector2,s:String,n:int,c:Color,width:=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
    glass.draw_string(FontFace,p.round(),s,align,width,n,c)

func _line(a:Vector2,b:Vector2,color:Color,w:=1.) -> void:
    glass.draw_line(a,b,color,w,true)

func _background() -> void:
    if not opened:return
    canvas.draw_rect(Rect2(Vector2.ZERO,canvas.size),Color("111916fa"))
    canvas.draw_rect(frame.get_rect().grow(1.),HAIR)
    canvas.draw_rect(frame.get_rect(),Color("202a25"))
    canvas.draw_rect(Rect2(canvas.size.x-SIDE,TOP,SIDE-25.,frame.size.y),Color("1d2824"))
    for i in range(0,ceili(frame.size.x),44):
        var x:=frame.position.x+i
        canvas.draw_line(Vector2(x,TOP),Vector2(x,frame.get_rect().end.y),Color("2c352f"),1.)
    for j in range(0,ceili(frame.size.y),44):
        var y:=TOP+j
        canvas.draw_line(Vector2(LEFT,y),Vector2(frame.get_rect().end.x,y),Color("2c352f"),1.)

func _draw_glass() -> void:
    if not opened:
        if waypoint.is_finite() and _allowed() and field.ui.visible: _bearing()
        return
    var w:=canvas.size.x
    var h:=canvas.size.y
    var sx:=w-SIDE
    var base:=frame.get_rect().end.y
    _write(Vector2(LEFT,31),"A S H F A L L     /     F I E L D   M A P",14,AMBER)
    _write(Vector2(LEFT-1.,61),"VERBOVE",32,IVORY)
    _write(Vector2(168,58),"UKRAINE     /     1980",16,SILVER)
    var focus:=on_ground(cursor)
    if not frame.get_rect().has_point(cursor) or focus.abs().x>700 or focus.abs().y>750: focus=here()
    var grid:="E  %04d     N  %04d     /     %.1f m"%[roundi(focus.x+700),roundi(750.-focus.y),get_parent().land.ground(focus.x,focus.y)]
    if hovered_plot!="": grid=hovered_plot+"    /    "+str(Plan.PARCELS[hovered_plot].title)
    elif hover>=0: grid=PLACES[hover][1]+"   /   "+_distance(Plan.PLACES[PLACES[hover][2]])
    elif not hovered_building.is_empty():
        grid="%02d    /    %s    /    Entrance"%[hovered_building.field,hovered_building.title]
    elif not hovered_field.is_empty():
        grid="%02d    /    %s"%[hovered_field.number,hovered_field.name]
        if w>1040.:
            grid+="    /    "+("Entrance" if at_gate else CROP_LABELS[hovered_field.crop])+"    /    %.2f ha"%hovered_field.hectares
    _write(Vector2(335,50),grid,18,IVORY,frame.get_rect().end.x-335.,HORIZONTAL_ALIGNMENT_RIGHT)
    _write(Vector2(w-200,50),"M     /     RETURN",17,AMBER,171.,HORIZONTAL_ALIGNMENT_RIGHT)
    _write(Vector2(sx+17.,TOP+29.),"FIELD INDEX",18,AMBER)
    _write(Vector2(sx+144.,TOP+29.),"FROM HERE",13,SILVER,96.,HORIZONTAL_ALIGNMENT_RIGHT)
    for i in PLACES.size():
        var hit:=_index_row(i)
        var row: Array=PLACES[i]
        var at: Vector2=Plan.PLACES[row[2]]
        var pinned:=waypoint.is_finite() and waypoint.is_equal_approx(at)
        if hover==i or pinned:
            glass.draw_rect(hit.grow_individual(6,0,4,0),Color("38433b"))
        _line(hit.position,Vector2(hit.end.x,hit.position.y),Color("364339"))
        var dot:=Vector2(hit.position.x+13.,hit.get_center().y)
        glass.draw_circle(dot,10.,AMBER if pinned or i==hover else Color("788476"),true,-1.,true)
        _write(dot+Vector2(-10,5),row[0],14,DARK,20.,HORIZONTAL_ALIGNMENT_CENTER)
        _write(dot+Vector2(24.,5.),row[1],17,IVORY,145.)
        _write(Vector2(hit.end.x-69.,dot.y+5.),_distance(at),16,SILVER,64.,HORIZONTAL_ALIGNMENT_RIGHT)
    _line(Vector2(sx+16.,base-83.),Vector2(w-44.,base-83.),HAIR)
    _write(Vector2(sx+17.,base-58.),"WAYPOINT" if waypoint.is_finite() else "ON FOOT",14,AMBER)
    if waypoint.is_finite():
        _write(Vector2(sx+17.,base-34.),destination,destination_size,IVORY,DESTINATION_WIDTH)
        _write(Vector2(sx+17.,base-13.),_distance(waypoint)+"    /    CLEAR    ×",15,SILVER)
    else:
        _write(Vector2(sx+17.,base-34.),"Choose a landmark",18,IVORY)
        _write(Vector2(sx+17.,base-13.),"or pin a spot on the map.",15,SILVER)
    _line(Vector2(LEFT,h-51.),Vector2(w-27.,h-51.),HAIR)
    var txt:="DRAG   Pan       WHEEL   Zoom       CLICK   Mark       RIGHT CLICK   Clear       HOME   Locate       0   Overview       L   Labels"
    if controller:
        txt="STICK   Pan       LB / RB   Zoom       A   Mark       X   Clear       Y   Locate       B   Return     /     ARROWS   Pan       ENTER   Mark"
    _write(Vector2(LEFT,h-21.),txt,16,IVORY,w-246.)
    _write(Vector2(w-233.,h-21.),"60 HOMES    /    40 FIELDS",15,SILVER,205.,HORIZONTAL_ALIGNMENT_RIGHT)
    # Scale and compass remain in the corners while the paper moves below.
    var tick:=100. if zoom<2.3 else (50. if zoom<4. else 25.)
    var length:=tick*scale_factor()
    var q:=frame.position+Vector2(16.,frame.size.y-17.)
    glass.draw_rect(Rect2(q-Vector2(8,21),Vector2(length+67.,29.)),Color("1f2924eb"))
    _line(q,q+Vector2(length,0),IVORY,2.)
    for t: float in [0.,.5,1.]:
        _line(q+Vector2(length*t,-6),q+Vector2(length*t,1),IVORY,2.)
    _write(q+Vector2(length+11.,-1.),"%d m"%roundi(tick),15,IVORY)
    var c:=Vector2(frame.get_rect().end.x-33.,TOP+44.)
    glass.draw_circle(c,22.,Color("1e2924e0"),true,-1,true)
    _write(c+Vector2(-9.,-7.),"N",15,IVORY,18.,HORIZONTAL_ALIGNMENT_CENTER)
    glass.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-3),c+Vector2(8,14),c+Vector2(0,10),c+Vector2(-8,14)]),IVORY)
    if controller:
        var aim:=frame.get_rect().get_center()
        for dir: Vector2 in [Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN]:
            _line(aim+dir*4.,aim+dir*13.,DARK,3.)
            _line(aim+dir*4.,aim+dir*13.,IVORY,1.)

func _distance(target: Vector2) -> String:
    var d:=here().distance_to(target)
    return "%d m"%roundi(d) if d<1000. else "%.2f km"%(d*.001)

func _bearing() -> void:
    var aim:Vector2=waypoint-here()
    var at:=Vector2(canvas.size.x*.5,37.)
    var heading:=wrapf(aim.angle()+PI*.5+player.global_rotation.y,-PI,PI)
    var point:=Vector2.UP.rotated(heading)
    var side:=point.orthogonal()
    glass.draw_rect(Rect2(at-Vector2(43,14),Vector2(86.,29.)),Color("0d130fbd"))
    var dot:=at-Vector2(26,0)
    if aim.length()<4.:
        glass.draw_circle(dot,5.,AMBER,true,-1,true)
    else:
        glass.draw_colored_polygon(PackedVector2Array([dot+point*9.,dot-point*7.+side*6.,dot-point*4.,dot-point*7.-side*6.]),AMBER)
    _write(at+Vector2(-13.,5.),_distance(waypoint),16,IVORY)
