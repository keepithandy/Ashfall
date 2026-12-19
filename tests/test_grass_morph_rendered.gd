extends SceneTree
const G = preload("res://scripts/environment/grass/grass_geometry.gd")
var errors := 0
var max_ratio := 0.0
func _initialize(): call_deferred("_run")
func _run():
 if DisplayServer.get_name()=="headless":
  push_error("Rendered endpoint fixture required");quit(1);return
 root.size=Vector2i(480,270)
 var w=Node3D.new();root.add_child(w)
 var c=Camera3D.new();w.add_child(c);c.position=Vector3(0.12,0.27,0.65);c.look_at(Vector3(0.1,0.1,0));c.current=true
 var light=DirectionalLight3D.new();w.add_child(light);light.rotation_degrees=Vector3(-60,-35,0)
 var env=WorldEnvironment.new();var e=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color(.2,.25,.3);e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color.WHITE;e.ambient_light_energy=1;env.environment=e;w.add_child(env)
 var mat=ShaderMaterial.new();mat.shader=G.SHADER;mat.set_shader_parameter("wind_strength",0.0);mat.set_shader_parameter("viewer_xz",Vector2.ZERO)
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.instance_count=2;mm.set_instance_transform(0,Transform3D.IDENTITY);mm.set_instance_custom_data(0,Color(.65,0,0,1));mm.set_instance_transform(1,Transform3D((Basis(Vector3.FORWARD,.24)*Basis(Vector3.UP,.55)).scaled(Vector3(.9,1.15,.9)),Vector3(.23,0,0)));mm.set_instance_custom_data(1,Color(.65,0,0,1))
 var node=MultiMeshInstance3D.new();node.multimesh=mm;w.add_child(node)
 var transition_mat=mat.duplicate();transition_mat.set_shader_parameter("detail_active",true)
 for style in range(4):
  for fine in range(2):
   for coarse in range(fine+1,3):
    for morph in range(4):
     var a=G.build(fine,style,mat,morph)
     var b=G.build(coarse,style,mat,0 if coarse==2 else morph)
     var t=G.transition_mesh(a,b,mat)
     for endpoint in range(2):
      node.material_override=null;mm.mesh=a if endpoint==0 else b
      for i in range(2): await process_frame
      await RenderingServer.frame_post_draw
      var expected:=root.get_texture().get_image()
      mm.mesh=t;node.material_override=transition_mat;transition_mat.set_shader_parameter("detail_blend",float(endpoint))
      for i in range(2): await process_frame
      await RenderingServer.frame_post_draw
      var actual:=root.get_texture().get_image()
      var d=0.0;var intensity=0.0
      var bg=expected.get_pixel(0,0)
      for y in range(expected.get_height()):
       for x in range(expected.get_width()):
        var p=expected.get_pixel(x,y);var q=actual.get_pixel(x,y)
        d+=absf(p.r-q.r)+absf(p.g-q.g)+absf(p.b-q.b)
        intensity+=absf(p.r-bg.r)+absf(p.g-bg.g)+absf(p.b-bg.b)
      var ratio=d/maxf(intensity,0.001);max_ratio=maxf(max_ratio,ratio)
      if ratio>0.25 or intensity<5.0:
       errors+=1
       print("ENDPOINT_BAD style=",style," pair=",fine,"->",coarse," morph=",morph," endpoint=",endpoint," ratio=",ratio," signal=",intensity)
 print("MORPH_ENDPOINTS errors=",errors," max_ratio=",max_ratio)
 w.free();quit(1 if errors else 0)


