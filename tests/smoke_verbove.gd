extends SceneTree
## --headless --fixed-fps 60 --script res://tests/smoke_verbove.gd -- --verbove
## Checks use a disposable ledger. The real controller drives every crossing.
const Land=preload("res://scripts/verbove/land.gd")
const Plan=Land.Plan
const Farmsteads=preload("res://scripts/terrain/verbove_farmsteads.gd")
const Roads=Land.Roads
const Profiles=preload("res://scripts/levels/crossroads_progress.gd")
var world
var field
var actor
var book
var failures:=0
var passed:=0
var entered:=0

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","")
    run.call_deferred()

func check(ok: bool,note: String) -> void:
    if ok:
        passed+=1
        print("PASS ",note)
    else:
        failures+=1
        push_error("FAIL "+note)

func frames(n: int) -> void:
    for i in n:await physics_frame

func key(code: Key,ctrl:=false) -> void:
    for pressed: bool in [true,false]:
        var e:=InputEventKey.new()
        e.keycode=code
        e.physical_keycode=code
        e.pressed=pressed
        e.ctrl_pressed=ctrl
        root.push_input(e,true)
        await process_frame

func click(p: Vector2,button:=MOUSE_BUTTON_LEFT) -> void:
    for pressed: bool in [true,false]:
        var e:=InputEventMouseButton.new()
        e.button_index=button
        e.position=p
        e.global_position=p
        e.pressed=pressed
        root.push_input(e,true)
        await process_frame

func run() -> void:
    create_timer(720.).timeout.connect(func():push_error("Verbove stalled");quit(2))
    var start:=Time.get_ticks_msec()
    world=load("res://scenes/levels/verbove.tscn").instantiate()
    print("MEASURE scene ms ",Time.get_ticks_msec()-start)
    check(not world.get_meta("construction_ready",false),"Fresh Verbove scene awaits construction")
    root.add_child(world)
    current_scene=world
    while not world.has_meta("play_ready"): await process_frame
    print("MEASURE ready ms ",Time.get_ticks_msec()-start)
    field=world.get_node("FieldExpedition")
    actor=field.player
    book=world.get_node("FieldMap")
    await frames(16)
    check(field.ready_for_play and actor.field_input_active() and actor.is_on_floor(),"Field controller ready")
    check(Profiles.verbove and field.profile.prefix.begins_with("user://verbove_") and not Profiles.valid_session_profile(Profiles.PLAYTEST_PROFILE),"Separate save namespace")
    check(world.get_node("Houses").get_child_count()==60 and book.plots.size()==60,"60 surveyed houses")
    check(world.get_node("Roads").get_child_count()==67 and Plan.BRIDGES.size()==6,"67 streets and paths, six bridges")
    check(field.furniture.size()==419 and field.profile.ephemeral,"419 search points and disposable ledger")
    var fleet: Array=world.find_children("*","",true,false).filter(func(n):return n.has_meta("vehicle_kind") or str(n.name).begins_with("VehicleCollision") or str(n.name).begins_with("VehicleSurfaces"))
    check(fleet.is_empty(),"No cars, vehicle bodies or vehicle collisions")
    var detail:=world.get_node("Aftermath") as Node3D
    var survey:Dictionary=detail.get_meta("survey")
    var assets:Dictionary=detail.get_meta("assets")
    check(survey.home_counts.size()==60 and survey.home_counts.values().min()>=4 and survey.indoor>=700 and survey.rooms>=350 and survey.door_intrusions==0,"Indoor litter in every house and clear door swings")
    check(assets.size()>=20 and assets.tin>=270 and assets.log>0 and assets.roots>0 and survey.field>9000 and survey.riverbank>2000,"Garden, field, forest and river dressing")
    check(assets.size()==26 and assets.saw>0 and assets.seat>0 and assets.drum>0 and survey.yard_sites>=40 and survey.public_sites>=24,"Site-specific salvage and weathered farm equipment")
    var contents:Dictionary=survey.outbuildings
    var stocked:=contents.size()==12
    for totals:Array in contents.values():
        if totals[0]<8 or totals[1]<80 or totals[2]<200:stocked=false
    check(stocked,"Distinct farm salvage, plants and litter for every outbuilding")
    _farms()
    var instance_total:=0
    var valid:=true
    for sector:Dictionary in detail.get("parcels").values():
        for batch: Array in sector.values():
            instance_total+=batch[0].size()/12
            valid=valid and batch[0].size()%12==0 and batch[1].is_finite()
    check(valid and instance_total>=int(detail.get_meta("instances")),"All decorative instance buffers are finite and complete")
    await _debug_dashboard()
    await _maps()
    await _routes()
    await _travel()
    _perforations()
    await _field_buildings()
    await _field_gates()
    await _patrol()
    print("VERBOVE PLAY ",passed," passed, ",failures," failed")
    world.queue_free()
    await process_frame
    await process_frame
    quit(1 if failures else 0)

func _debug_dashboard() -> void:
    var lab=world.get_node("PostLab")
    var regular=field.threat
    var live:float=world.sky_hour
    var cycle:float=world.sky_cycle_minutes
    await key(KEY_QUOTELEFT)
    if not lab.opened:
        check(false,"Backtick opens dashboard console")
        return
    var con=lab.console
    var game=lab.game
    check(paused and con.visible and con.prompt.has_focus() and not lab.panel.visible,"Backtick focuses the console and pauses play")
    check("spawn patrol" in con.run("help") and "Clock" in con.run("help timescale"),"Command help and filtering")
    con.prompt.text="spa"
    await key(KEY_TAB)
    check(con.prompt.text=="spawn patrol ","Tab completes the patrol command")
    con.prompt.text="time 18:30"
    await key(KEY_ENTER)
    await key(KEY_UP)
    check(con.prompt.text=="time 18:30" and world.sky_hour==18.5 and lab.preview_time<0.,"Console entry, history and game time")
    await key(KEY_DOWN)
    con.submit("timescale 0")
    con.submit("time 24:70")
    con.submit("spawn patrol -2")
    check(world.sky_cycle_minutes==0. and world.sky_hour==18.5 and game.patrols.is_empty(),"Malformed commands leave the clock and world alone")
    con.submit("spawn patrol 5")
    con.submit("spawn patrol")
    check(game.patrols.size()==6 and field.threat==regular and not regular.active,"Repeated spawns leave the assignment patrol alone")
    if game.patrols.size()>=2:
        var first=game.patrols.front()
        var start:Vector3=first.global_position
        var spaced:=true
        for unit in game.patrols:
            for other in game.patrols:
                if unit!=other and unit.global_position.distance_to(other.global_position)<1.1: spaced=false
        check(spaced and -field.camera.global_basis.z.dot((start-actor.global_position).normalized())>.95,"Practice group stands ahead without overlap")
        var target:Vector2=lab.preview.camera.unproject_position(start+Vector3.UP*1.35)
        await click(target)
        check(game.selected==first,"Pick a paused patrol before physics resumes")
        con.submit("tai")
        con.submit("hud")
        await key(KEY_QUOTELEFT)
        await frames(10)
        check(not paused and actor.field_input_active() and game.hud.visible and world.sky_hour==18.5 and first.global_position==start,"Live readout, clock and frozen test group persist after console closes")
        await key(KEY_F4)
        check(lab.panel.play.visible and lab.panel.hold_ai.button_pressed,"Game page reflects console changes")
        lab.set_hour(12.)
        check(world.sky_hour==18.5,"Clock preview stays separate")
        await click(lab.panel.apply_time.get_global_rect().get_center())
        check(world.sky_hour==12. and lab.preview_time<0.,"Apply the preview to the live clock")
        await key(KEY_QUOTELEFT)
        con.submit("tai")
        await key(KEY_ESCAPE)
        check(lab.opened and lab.panel.visible and paused and not con.visible,"Console returns to the dashboard when opened from F4")
        await key(KEY_F4)
        await frames(62)
        check(first.global_position.distance_to(start)>.5 and first.simulation_seconds>.8,"Practice patrol uses the real controller")
        await key(KEY_QUOTELEFT)
        con.submit("disable")
        check(game.patrols.size()==5 and game.selected==null,"Remove only the selected practice actor")
    con.submit("reset")
    check(game.patrols.is_empty() and not game.is_processing() and not game.is_physics_processing() and world.sky_cycle_minutes==cycle and absf(world.sky_hour-live)<.01,"Reset clears practice and restores the clock")
    await key(KEY_ESCAPE)
    await frames(2)
    check(not lab.opened and not paused and field.threat==regular and not regular.active and get_nodes_in_group("debug_patrol").is_empty(),"No practice actors remain after reset")

func _maps() -> void:
    var start:Vector3=actor.global_position
    await key(KEY_M)
    check(paused and actor.controls_locked and book.opened,"M opens map and pauses gameplay")
    var spot:Vector2=book.frame.position+book.frame.size*Vector2(.41,.55)
    var prior:Vector2=book.on_ground(spot)
    var zoom:float=book.zoom
    await click(spot,MOUSE_BUTTON_WHEEL_UP)
    check(book.zoom>zoom and book.on_ground(spot).distance_to(prior)<.02,"Zoom around cursor")
    await click(book._index_row(3).get_center())
    check(book.PLACES[3][0]=="D" and book.destination=="Police station"
        and book.waypoint.distance_to(Plan.PLACES.Militia)<.01,"D selects the police station")
    await click(book._index_row(8).get_center())
    check(book.PLACES[8][0]=="J" and book.destination=="Water tower"
        and book.waypoint.distance_to(Plan.PLACES.Tower)<.01,"J selects the water tower")
    await click(spot,MOUSE_BUTTON_RIGHT)
    check(not book.waypoint.is_finite(),"Clear marker")
    var corn:Dictionary=Roads.Fields.farms[8]
    book.zoom=4.2
    book.centre=corn.origin
    await click(book.frame.position+book.projected(corn.origin))
    check(book.waypoint.distance_to(corn.origin)<.12 and book.destination.begins_with("09") and book.hovered_field.name==corn.name,"Numbered fields preserve precise pins")
    await click(book.frame.position+book.projected(corn.gate)+Vector2(2.,1.))
    check(book.at_gate and book.waypoint.distance_to(corn.gate)<.05,"Farm entrance marker snaps to the gate")
    var pins:=0
    for site:Dictionary in Farmsteads.SITES:
        book.zoom=4.53
        book.centre=site.at
        await click(book.frame.position+book.projected(site.at))
        if book.waypoint.distance_to(Farmsteads.threshold(site))<.05 and book.destination==site.title:pins+=1
    check(pins==Farmsteads.SITES.size(),"Barn and shed footprints pin the correct entrance")
    await key(KEY_HOME)
    check(book.centre.distance_to(book.here())<.1,"Locate player")
    var lot:Dictionary=book.plots[0]
    await click(book.frame.position+book.projected(lot.at))
    check(book.waypoint.distance_to(lot.gate)<.12,"Plot marker resolves to the gate")
    await key(KEY_F4)
    var lab=world.get_node_or_null("PostLab")
    check(lab!=null and not lab.opened,"Map blocks unrelated shortcuts")
    await key(KEY_ESCAPE)
    check(not paused and not book.opened and not actor.controls_locked and actor.global_position.distance_to(start)<.08,"Return to the same spot")
    if lab:
        await key(KEY_F4)
        check(lab.opened and paused and lab.label=="Cold Ash" and lab.look.vb_growth>1.,"Cold Ash live in Post Lab")
        var ash:Dictionary=lab.LOOKS.preset("Ash Wednesday")
        check(lab.look.bars==0 and lab.look.ash>0. and lab.look.ash<ash.ash and lab.look.grain<ash.grain,
            "Full frame with lighter ash and grain than Ash Wednesday")
        await key(KEY_M)
        check(not book.opened and lab.opened,"Map respects Post Lab")
        var old:float=lab.look.vb_rain
        lab.edit("vb_rain",.09)
        var soil:ShaderMaterial=world.get_node("Terrain").get_child(0).get_node("Soil").mesh.surface_get_material(0)
        check(absf(soil.get_shader_parameter("rain")-.09)<.01,"Post Lab rain updates ground")
        var wet_shells:bool=world._farm_finishes.size()>=6
        for material:ShaderMaterial in world._farm_finishes:
            wet_shells=wet_shells and absf(material.get_shader_parameter("rain")-.09)<.001
        check(wet_shells,"Wet surfaces control reaches shared farm timber and roofing")
        lab.edit("vb_rain",old)
        var density:float=lab.rig.env.fog_density
        check(lab.look.vb_local_fog==0.,"Local fog starts off")
        lab.panel._place_fog()
        var anchor:Vector3=lab.rig.fog_center
        var offset:Vector3=anchor-lab.preview.original.global_position
        offset.y=0.
        check(absf(offset.length()-12.)<.01 and absf(anchor.y-world.land.surface_height_at(anchor.x,anchor.z))<.001,"Fog placed on the ground 12 m ahead")
        lab.edit("vb_local_fog",.72)
        check(is_equal_approx(lab.rig.depth.get_shader_parameter("bank_density"),.72) and lab.rig.env.fog_density==density,"Local fog has independent density")
        lab.set_hour(9.)
        lab.edit("shafts",.8)
        var sun_color:Vector3=lab.rig.depth.get_shader_parameter("bank_sun")
        check(sun_color.x>0. and lab.rig.depth.get_shader_parameter("shafts")==.8,"Light shafts use the daytime key light in local fog")
        check(lab.look.vb_cloud_shadow==0.,"Cloud shadows start off")
        lab.edit("vb_cloud_shadow",.85)
        var cloud_time:float=lab.rig.depth.get_shader_parameter("cloud_seconds")
        lab.rig.tick(1.)
        check(lab.rig.depth.get_shader_parameter("cloud_strength")>0. and lab.rig.depth.get_shader_parameter("cloud_seconds")>cloud_time,"Cloud shadows drift in daylight")
        var day_shadow:float=lab.rig.depth.get_shader_parameter("cloud_strength")
        lab.rig.frozen=true
        cloud_time=lab.rig.depth.get_shader_parameter("cloud_seconds")
        lab.rig.tick(1.)
        check(lab.rig.depth.get_shader_parameter("cloud_seconds")==cloud_time,"Freeze FX holds cloud shadows")
        lab.rig.frozen=false
        var cover:float=lab.look.overcast
        lab.edit("overcast",-.55)
        check(lab.rig.depth.get_shader_parameter("cloud_strength")==0.,"Clear skies remove cloud shadows")
        lab.edit("overcast",cover)
        lab.set_hour(0.)
        check(lab.rig.depth.get_shader_parameter("bank_sun")==Vector3.ZERO,"Moonlight does not trigger sunlight in local fog")
        var moon_color:Vector3=lab.rig.depth.get_shader_parameter("bank_moon")
        var night_shadow:float=lab.rig.depth.get_shader_parameter("cloud_strength")
        if world.weather:
            check(moon_color.z>moon_color.x and moon_color.x>0. and moon_color.length()<sun_color.length(),"Local fog receives the cooler, weaker moon key")
            check(night_shadow>0. and night_shadow<day_shadow,"The moon casts subtler cloud shadows")
        else:
            check(moon_color==Vector3.ZERO and night_shadow==0.,"Headless simulation has no moonlight renderer")
        lab.edit("vb_cloud_shadow",0.)
        lab.edit("shafts",0.)
        lab.set_hour(-1.)
        var charge:float=field._flashlight_remaining_ms()
        var lamp:SpotLight3D=lab.preview.lamp
        lamp.hide()
        await key(KEY_L)
        check(lab.rig.depth.get_shader_parameter("lamp_range")==lamp.spot_range and lab.rig.depth.get_shader_parameter("lamp_origin")==lamp.global_position,"Local fog follows the preview lamp")
        await key(KEY_L)
        check(lab.rig.depth.get_shader_parameter("lamp_range")==0. and field._flashlight_remaining_ms()==charge,"Switching off clears scattering without spending charge")
        lab.shot(12)
        await frames(3)
        check(lab.preview.camera.has_meta("verbove_survey") and lab.rig.env.fog_density<density*.17,"Aerial farm survey camera")
        var speed:HSlider=lab.panel.fly_speed
        check(speed.value==3. and lab.preview.movement_speed(true)==13.,"Default flight and Shift speeds")
        speed.value=speed.max_value
        check(lab.preview.movement_speed(false)==300. and lab.preview.movement_speed(true)==1300. and lab.panel.speed_label.text=="300 m/s","Fly speed slider and Shift boost")
        var toggle:Button=lab.panel.full_map
        toggle.button_pressed=true
        toggle.pressed.emit()
        lab.preview.camera.global_position.y=4000.
        await frames(2)
        check(lab.preview.camera.far>=10000. and lab.rig.env.fog_density==0.,"Full map from high altitude")
        lab.shot(0)
        await frames(2)
        check(speed.value==300. and lab.preview.fly_speed==300.,"Fly speed survives shot changes")
        check(lab.preview.camera.far>=10000. and world.get_node("LocalNature").skyline[0].visibility_range_end==0.,"Full map survives camera changes")
        var player_far:float=lab.preview.original.far
        await key(KEY_F4)
        check(not lab.opened and field.camera.current and field.camera.far==player_far and is_equal_approx(lab.rig.env.fog_density,density),"Closing F4 restores gameplay range and haze")
        await key(KEY_F4)
        check(speed.value==300. and lab.preview.movement_speed(false)==300. and lab.panel.speed_label.text=="300 m/s","F4 remembers fly speed")
        check(toggle.button_pressed and lab.preview.camera.far>=10000. and lab.rig.env.fog_density==0.,"F4 remembers full map")
        toggle.button_pressed=false
        toggle.pressed.emit()
        await frames(2)
        check(lab.preview.camera.far==lab.preview.original.far and is_equal_approx(lab.rig.env.fog_density,density),"Restore normal distance and haze")
        speed.value=47.
        await key(KEY_F4)
        await key(KEY_F4)
        check(not toggle.button_pressed and lab.preview.camera.far==player_far and lab.preview.fly_speed==47.,"F4 remembers a revised speed with full map off")
        var views:bool=lab.panel.shots.item_count==world.VERBOVE_CAMERAS.size()
        for id in range(17,23):
            lab.shot(id)
            await frames(2)
            var here:Vector3=world.VIEWS[id][0]
            views=views and lab.preview.camera.global_position.distance_to(world.land.here(Vector2(here.x,here.z),here.y))<.02
        check(views,"Six Post Lab farm views resolve to their surveyed positions")
        lab.shot(15)
        await frames(3)
        check(not lab.preview.camera.has_meta("verbove_survey") and absf(lab.rig.env.fog_density-density)<.00001 and lab.preview.camera.far==lab.preview.original.far,"Low-level preview restores haze and range")
        await key(KEY_F4)
        check(not paused and actor.field_input_active(),"Post Lab gives back motion")
        check(lab.rig.depth.get_shader_parameter("bank_center")==anchor and lab.rig.state.vb_local_fog==.72,"Fog stays anchored across cameras and F4")
        lab.edit("vb_local_fog",0.)
        check(lab.rig.depth.get_shader_parameter("bank_density")==0. and lab.rig.env.fog_density==density,"Clear only removes local fog")
    book.mark(Vector2.INF)
    book.visible=false
    if paused:
        paused=false
        actor.controls_locked=false

func _routes() -> void:
    await physics_frame
    var space:PhysicsDirectSpaceState3D=world.get_world_3d().direct_space_state
    var query:=PhysicsRayQueryParameters3D.new()
    query.collision_mask=1
    query.exclude=[actor.get_rid()]
    var failures_at:={}
    var checks:=0
    var longest:=0.
    var grade:=0.
    for street: String in Plan.STREETS:
        var line:=Roads.path(street)
        for i in range(1,line.size()):
            var a:=line[i-1]
            var b:=line[i]
            var length:=a.distance_to(b)
            longest+=length
            var n:=maxi(1,ceili(length/2.))
            var prev:Vector3=world.land.here(a)
            for j in range(1,n+1):
                var p:=a.lerp(b,float(j)/n)
                var point:Vector3=world.land.here(p)
                grade=maxf(grade,absf(point.y-prev.y)/maxf(.001,length/n))
                prev=point
                query.from=point+Vector3.UP*1.6
                query.to=point-Vector3.UP*.279
                var hit:=space.intersect_ray(query)
                if hit.is_empty() or absf(hit.position.y-point.y)>.31:
                    if not failures_at.has(street):
                        failures_at[street]=[point,str(hit.collider.get_path()) if not hit.is_empty() else "no hit"]
                checks+=1
    print("MEASURE ",checks," samples over ",longest," m, max grade=",grade," conflicts=",failures_at)
    check(failures_at.is_empty(),"Every street centreline has walkable support")
    var gate_errors:=[]
    for lot:Dictionary in book.plots:
        var g:Vector3=world.land.here(lot.gate)
        query.from=g+Vector3.UP*1.566
        query.to=g-Vector3.UP*.309
        var hit:=space.intersect_ray(query)
        if hit.is_empty() or absf(hit.position.y-g.y)>.34:
            gate_errors.append([lot.id,str(hit.collider.get_path()) if not hit.is_empty() else "no hit"])
    print("MEASURE gate discrepancies ",gate_errors)
    check(gate_errors.is_empty(),"All 60 gates sit on walkable ground")


func _walk(origin: Vector3,direction: Vector3,reach: float) -> bool:
    actor.set_arrival(origin,atan2(-direction.x,-direction.z))
    await frames(19)
    var distance:=0.
    var stuck:=0
    var fall:=0
    var limit:=ceili(60.*(reach/1.3+2.))
    Input.action_press("ashfall_forward")
    for i in limit:
        await physics_frame
        var moved: float=(actor.global_position-origin).dot(direction)
        if moved>=reach:break
        if moved-distance<.002:stuck+=1
        else:stuck=0
        if actor.is_on_floor():fall=0
        else:fall+=1
        distance=moved
        if stuck>32 or fall>25:break
    Input.action_release("ashfall_forward")
    await frames(14)
    var delta: Vector3=actor.global_position-origin
    var ok:bool=actor.is_on_floor() and delta.dot(direction)>=reach-.06 and absf(delta.dot(direction.cross(Vector3.UP)))<.41
    if not ok: print("MEASURE walk from ",origin," to ",actor.global_position," projected ",delta.dot(direction)," expected ",reach," stuck ",stuck," fall ",fall)
    return ok

func _travel() -> void:
    for lot:Node3D in world.get_node("VillageDestinations").get_children():
        if not lot.has_meta("entry_local"): continue
        entered+=1
        var entry:Vector3=lot.get_meta("entry_local")
        var start:=lot.to_global(entry+Vector3(0,.116,3.25))
        check(await _walk(start,-lot.global_basis.z,4.59),"Walk into "+str(lot.name))
    check(entered==9 and world.has_node("VillageDestinations/VillageSchool"),"All nine public interiors tested, including the school")
    for key_name:String in Plan.BRIDGES:
        var spec:Dictionary=Plan.BRIDGES[key_name]
        var start:Vector3=world.land.here(spec.at-Vector2.RIGHT*(spec.span*.5+2.7),.12)
        check(await _walk(start,Vector3.RIGHT,spec.span+5.23),"Cross "+key_name+" on foot")

func _field_gates() -> void:
    # Use the actual capsule and level meshes. A clear survey line alone
    # missed verge poles and a tree just past an orchard gate.
    var metres:=0.
    for farm:Dictionary in Roads.Fields.farms:
        var road:Vector2=farm.approach
        var target:Vector2=farm.entry_end
        var direction:=road.direction_to(target)
        var length:=road.distance_to(target)
        metres+=length
        var start:Vector3=world.land.here(road,.16)
        var clear:=await _walk(start,Vector3(direction.x,0.,direction.y),length)
        check(clear,"Walk from road into %02d %s"%[farm.number,farm.name])
    print("MEASURE ",Roads.Fields.farms.size()," farm entrances, ",snappedf(metres,.1)," m on foot")

func _patrol() -> void:
    actor.set_arrival(world.land.here(Vector2(1.,169.),.179),0.)
    await frames(15)
    var single=field.threat
    check(world.find_children("RoadPatroller*","",true,false).size()==1 and field.threat_enabled and not single.active,"One patroller reserved before assignment")
    field._open("briefing")
    field._accept()
    check(field.threat==single and single.active and single.visible and field.open_view.is_empty() and bool(field.profile.data.active),"Assignment starts the single patrol")
    var signatures:={}
    for i in range(1,6):
        if i>1: single.start_patrol(i)
        var p:Vector3=single.global_position
        var n:int=single.patrol_route.size()
        signatures[hash(single.patrol_route)]=true
        var longest:=0.
        var unsafe:=0
        for j in n:
            var pt:Vector2=single.patrol_route[j]
            longest=maxf(longest,pt.distance_to(single.patrol_route[(j+1)%n]))
            if world.land.refuge(world.land.here(pt)): unsafe+=1
        await frames(199)
        var moved:float=single.global_position.distance_to(p)
        print("MEASURE patrol run=",i," stops=",n," max leg=",longest," moved=",moved," protected=",unsafe)
        check(field.threat==single and single.active and moved>1.7 and n>25 and longest<34. and unsafe==0,"Patrol cycle "+str(i))
    check(signatures.size()==5 and world.find_children("RoadPatroller*","",true,false).size()==1,"Five circuits on one actor")
    single.stop_patrol()


func _wear(at:Vector2,atlas:Image) -> float:
    var st:Vector2=(at+Vector2(700,750))/Vector2(1400,1500)
    return atlas.get_pixelv(Vector2i(st*Vector2(atlas.get_size()))).g

func _two_tracks(farm:Dictionary,atlas:Image) -> bool:
    var start:Vector2=farm.approach
    var gate:Vector2=farm.gate
    var dir:=start.direction_to(gate)
    var normal:=dir.orthogonal()
    var at:=gate+dir*.75
    var inner:=_wear(at,atlas)
    # Sample the tyre bands rather than assuming that a meandering rut
    # always lies directly on the centre of a 34 cm survey cell.
    for sign_axis:float in [-1.,1.]:
        var tire:=0.
        for width:float in [.51,.65,.80,.94,1.034]:
            tire=maxf(tire,_wear(at+normal*width*sign_axis,atlas))
        var tail:=_wear(gate+dir*6.4+normal*.77*sign_axis,atlas)
        if tire<.40 or inner>tire-.125 or tail>.24:return false
    return true

func _farms() -> void:
    var area:=0.
    var surveyed:=0
    var tracks:=0
    var orchard:=0
    var aligned:=0
    var distinct:=true
    var clear:=true
    var crops:=[0,0,0,0]
    var atlas:=load("res://scenes/terrain/verbove_streets.res") as Image
    for farm:Dictionary in Roads.Fields.farms:
        if _two_tracks(farm,atlas):tracks+=1
        var boundary:PackedVector2Array=farm.boundary
        var part:=0.
        var sources:=0
        var matches:=0
        for i in range(1,boundary.size()):
            part+=boundary[i-1].cross(boundary[i])
            clear=clear and not Roads.reserved(boundary[i])
        if boundary.size()>=10 and farm.tracks.size()>=2 and absf(part)>1800.:
            surveyed+=1
        area+=absf(part)*.5
        for other:Dictionary in Roads.Fields.farms:
            if other==farm:break
            if not farm.bounds.intersects(other.bounds):continue
            if not Geometry2D.intersect_polygons(farm.polygon,other.polygon).is_empty():distinct=false
        if farm.crop==3:orchard+=1
        crops[farm.crop]+=1
        for run:PackedVector2Array in farm.tracks:
            var p:=run[run.size()/2]
            if Roads.Fields.distance_to_edge(farm,p,4.)<3.45 or Roads.reserved(p,2.):continue
            var owner:=Roads.Fields.owner_at(p)
            var pixel:=Vector2i((p+Vector2(700,750))/Vector2(1400,1500)*atlas.get_size().x)
            var alpha:=atlas.get_pixelv(pixel).a
            sources+=1
            if owner.get("name","")==farm.name and Roads.lot_at(p)==3 and absf(alpha-(farm.crop+1)*.25)<.004:
                matches+=1
        if matches>0 and sources==matches:aligned+=1
        else:print("MISMATCH ",farm.name," ",sources," ",matches)
    print("MEASURE farmland ",area," m2 ",crops," survey ",surveyed," aligned ",aligned)
    check(Roads.Fields.farms.size()==40 and surveyed==40 and area>347000. and area<352000.,"40 non-rectangular field footprints fit the land survey")
    check(tracks==40,"Paired cart tracks at every gate fade into the field")
    check(distinct and clear,"All fields avoid adjacent crops and road reservations")
    check(aligned==40,"Field survey, crop mask and ground classification agree on worked rows")
    var nature=world.get_node("LocalNature")
    check(orchard==6 and nature.get_meta("orchard_trees")>=310,"Six planted orchard belts")
    var stacks:PackedVector2Array=nature.get_meta("stack_locations")
    var safe:=stacks.size()>=14
    for p in stacks:
        safe=safe and not Roads.reserved(p,3.) and Roads.Fields.owner_at(p,-3.).get("crop",-1)==1
    check(safe,"Pole stacks sit inside meadows well clear of traffic")


func _field_buildings() -> void:
    var area:=world.get_node("FieldBuildings") as Node3D
    var audio:=world.get_node("EnvironmentalAudio") as Node
    var barns:=0
    var clear:=true
    var sound:=true
    var total:=0.
    var count:=0
    for site:Dictionary in Farmsteads.SITES:
        var shell:=area.get_node(NodePath(site.id)) as Node3D
        var gate:=Farmsteads.threshold(site)
        var width:float=site.span.x*.5
        var depth:float=site.span.y*.5
        var tangent:Vector2=Vector2(1.,0.).rotated(-deg_to_rad(site.angle))
        var normal:Vector2=Vector2(0.,1.).rotated(-deg_to_rad(site.angle))
        if Farmsteads.barn(site):barns+=1
        for i in range(-ceili(width),ceili(width)+1):
            for j in range(-ceili(depth),ceili(depth)+1):
                var at:Vector2=site.at+tangent*clampf(i,-width,width)+normal*clampf(j,-depth,depth)
                if Roads.lot_at(at,.66)>=0 or Roads.reserved(at,.88) or Roads.Fields.access_reserved(at,.754):
                    clear=false
                    print("CONFLICT ",site.id," ",at)
        var lane:Vector2=site.lane
        var dir:=lane.direction_to(gate)
        var dist:=lane.distance_to(gate)
        var through:=1.317
        var entry:=shell.to_global(Vector3(0.,0.,depth))
        var aligned:=Vector2(entry.x,entry.z).distance_to(gate)<.02
        var entered_ok:=await _walk(world.land.here(lane,.131),Vector3(dir.x,0.,dir.y),dist+through)
        var local:Vector3=shell.to_local(actor.global_position)
        var inside:float=depth-local.z
        if not audio.inside or audio.current_surface!=shell.get_meta("floor_sound"):sound=false
        var ok:=aligned and entered_ok and inside>.83 and absf(local.y)<.12
        if not ok:print("MEASURE ",site.id," entry local ",local," door ",depth," m")
        check(ok,"Walk from lane through "+str(site.title))
        var outward:=shell.global_basis.z
        var exit_ok:=await _walk(shell.to_global(Vector3(0.,.08,depth-1.27)),outward,4.48)
        if exit_ok and not audio.inside:count+=1
        else:print("MEASURE failed exit ",site.title," inside ",audio.inside)
        total+=dist+through+4.48
    check(barns==4 and area.get_child_count()==12,"Four barns and eight small farm sheds")
    check(clear,"No crop, gate, lot or road intrusions")
    check(sound,"Footstep surface changes at each threshold")
    check(count==12,"Walk back out of all twelve buildings")
    print("MEASURE ",count," farm exits, ",snappedf(total,.1)," m of approaches and thresholds")


func _perforations() -> void:
    var space:PhysicsDirectSpaceState3D=world.get_world_3d().direct_space_state
    var ventilated:=0
    var intact:=0
    var exposed:=0
    for site:Dictionary in Farmsteads.SITES:
        var shell:=world.get_node("FieldBuildings/"+site.id) as Node3D
        var w:float=site.span.x*.5
        var d:float=site.span.y*.5
        var leaks:=0
        var covered:=0
        var gaps:=0
        var boards:=0
        for i in 33:
            var x:=lerpf(-w+.24,w-.24,(i+.51)/33.)
            for j in 17:
                var z:=lerpf(-d+.23,d-.23,(j+.38)/17.)
                var start:=shell.to_global(Vector3(x,1.83,z))
                var query:=PhysicsRayQueryParameters3D.create(start,start+Vector3.UP*6.,1)
                var hit:=space.intersect_ray(query)
                if hit.is_empty():leaks+=1
                elif hit.collider==shell.get_node("Structure"):covered+=1
                # A milk shed protects its rear workbench with a solid wall.
                # Test the gable windows on masonry buildings and broken rear
                # cladding on timber buildings, at standing eye level.
                var height:=1.231+j*.044
                var start_wall:=Vector3(x,height,-d+.327)
                var across:=Vector3.FORWARD
                if site.kind in ["byre","stone"]:
                    start_wall=Vector3(-w+.327,height,x*d/w)
                    across=Vector3.LEFT
                var from:=shell.to_global(start_wall)
                var to:=from+shell.global_basis*across*.719
                var wall:=space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1))
                if wall.is_empty():gaps+=1
                elif wall.collider==shell.get_node("Structure"):boards+=1
        if covered>47:intact+=1
        if leaks>0 and site.kind!="thatch":exposed+=1
        if gaps>0 and boards>0:ventilated+=1
        print("RAYS ",site.id," roof ",covered," sky ",leaks," wall ",boards," gaps ",gaps)
    check(intact==12 and exposed==11,"Rafters block sight and torn sheets leave real gaps")
    check(ventilated==12,"Wall gaps, windows and their solid surrounds register")
