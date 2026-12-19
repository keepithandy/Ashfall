extends SceneTree
# Deterministic geometry checks; no game scene or GPU readback is required.
const G=preload("res://scripts/environment/grass/grass_geometry.gd")
var failures:=0
func _initialize():
 var material:=ShaderMaterial.new();material.shader=G.SHADER
 for style in range(4):
  for fine_tier in range(2):
   for coarse_tier in range(fine_tier+1,3):
    for morph in range(G.MORPH_COUNT):
     var fine=G.build(fine_tier,style,material,morph)
     var coarse=G.build(coarse_tier,style,material,0 if coarse_tier==2 else morph)
     var transition=G.transition_mesh(fine,coarse,material)
     _expect(transition!=null,"Supported grass mesh exceeded encoding bounds")
     if transition==null: continue
     var a=fine.surface_get_arrays(0);var b=coarse.surface_get_arrays(0);var t=transition.surface_get_arrays(0)
     var ai:PackedInt32Array=a[Mesh.ARRAY_INDEX];var bi:PackedInt32Array=b[Mesh.ARRAY_INDEX];var ti:PackedInt32Array=t[Mesh.ARRAY_INDEX]
     _expect(ti.size()==ai.size(),"Transition changed the fine tier triangle count")
     _expect(bi.size()<=ti.size(),"Coarse mesh has extra triangles")
     var bounds:AABB=transition.custom_aabb
     for i in range(ti.size()):
      var index:int=ti[i]
      var original:Vector3=a[Mesh.ARRAY_VERTEX][ai[i]]
      _expect(t[Mesh.ARRAY_VERTEX][index].is_equal_approx(original),"Fine endpoint vertex changed")
      var coarse_pos:Vector3=b[Mesh.ARRAY_VERTEX][bi[i]] if i<bi.size() else Vector3.ZERO
      var uv:Vector2=t[Mesh.ARRAY_TEX_UV][index];var uv2:Vector2=t[Mesh.ARRAY_TEX_UV2][index]
      var code:=roundi(uv.x*4194303.0)
      var decoded:=Vector3(float((code>>11)&2047)/2047.0-0.5,uv2.y,float(code&2047)/2047.0-0.5)
      _expect(decoded.distance_to(coarse_pos)<0.0008,"Coarse endpoint position quantization exceeded its bound")
      if i<bi.size(): _expect(bounds.has_point(coarse_pos),"Transition culling bounds omit coarse geometry")
 # An unsupported future mesh must fall back to the prior handoff safely.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_normal(Vector3.UP);st.set_color(Color.WHITE);st.set_uv(Vector2.ZERO);st.set_uv2(Vector2.ZERO)
 st.add_vertex(Vector3(.6,0,0));st.add_vertex(Vector3(.6,.1,0));st.add_vertex(Vector3(.6,0,.1));st.index()
 var too_wide:=st.commit();var fine=G.build(0,1,material,0)
 _expect(G.transition_mesh(fine,too_wide,material)==null,"Unsupported mesh did not trigger fallback")
 print("GRASS_MORPH_MESH: ","PASS" if failures==0 else "FAIL"," failures=",failures)
 quit(0 if failures==0 else 1)
func _expect(condition:bool,message:String)->void:
 if not condition:
  failures+=1
  if failures<=8: push_error(message)

