extends RefCounted
## The same ranges drive the inspector, individual resets and untrusted JSON validation.
const VERSION := 1
const ROOT := "user://post_lab"
const TABS := ["Grade", "Light", "Depth", "Lens", "Film", "Tools"]
const VIEWS := ["Final image", "Linear depth", "Surface normals", "SSAO only", "Focus plane", "Contact shadows", "Indirect light", "Reflection hits", "Luminance", "Clipping", "False color", "Edge contrast", "Bloom mask", "Motion vectors"]
const SHOTS := ["Player camera","South Road","W03  /  Courtyard","W03  /  Interior","N04  /  Approach","E01  /  Interior","W04  /  Terrace","Road  /  Sunset"]
# [tab, heading, [key, label, initial, min, max, step, help] ... ] or a list of choices.
const GROUPS := [
    [0, "Exposure & color", [
        ["exposure","Exposure",1.,.35,1.8,.01,"Scene exposure multiplier before tone mapping."],
        ["contrast","Contrast",1.,.65,1.45,.01,"Multiplies the player's contrast setting."],
        ["saturation","Saturation",1.,0.,1.6,.01,"Multiplies field saturation. Zero gives monochrome."],
        ["temperature","Temperature",0.,-1.,1.,.01,"Cool blue to warm amber."],
        ["tint","Green / magenta",0.,-1.,1.,.01,"Negative values push the palette toward sickly green."],
        ["vibrance","Vibrance",0.,-1.,1.,.01,"Target muted colors more strongly than vivid ones."],
        ["tonemap","Tone mapping",0,["Scene","Linear","Reinhard","Filmic","ACES","AgX"],"Change the environment tone mapper."],
        ["white","White point",1.,.5,4.,.05,"Highlight reference for Reinhard, Filmic and ACES."]
    ]],
    [0, "Color lookup table", [
        ["lut","3D LUT",0,["None","Cyanotype","Oxide","Sodium","Custom .cube"],"Apply a film stock or read custom.cube from Tools > Folder."],
        ["lut_mix","LUT intensity",1.,0.,1.,.01,"Blend the selected lookup table over the graded image."]
    ]],
    [0, "Tonal range", [
        ["lift","Black lift",0.,-.1,.15,.002,"Move the toe of the curve. Affects deep shadows most."],
        ["gamma","Midtone gamma",1.,.65,1.5,.01,"Adjust midtone brightness while retaining endpoints."],
        ["gain","Gain",1.,.6,1.5,.01,"Post-tonemap white gain."],
        ["shadows","Shadow detail",0.,-1.,1.,.01,"Darken or recover near blacks without moving true black."],
        ["highlights","Highlight roll-off",0.,0.,1.,.01,"Control bright skies, lamps and flashlight hotspots."],
        ["shadow_tint","Shadow coolness",0.,-1.,1.,.01,"Cool the shadows or warm them with negative values."],
        ["highlight_tint","Sun warmth",0.,-1.,1.,.01,"Add isolated pale gold to highlights."],
        ["local","Local exposure",0.,0.,1.,.01,"Balance broad patches of high and low luminance."],
        ["meter","Auto exposure",0.,0.,1.,.01,"Instant screen-average compensation. Limited to avoid lifting black nights."]
    ]],
    [0, "Selective color", [
        ["wood","Orange saturation",1.,0.,1.6,.01,"Isolate warm timber, terracotta and rust by hue."],
        ["greens","Foliage saturation",1.,0.,1.6,.01,"Selective greens including ivy and grass."],
        ["cyan","Blue saturation",1.,0.,1.6,.01,"Target blue and cyan skies and painted finishes."],
        ["bleach","Bleach bypass",0.,0.,1.,.01,"High-contrast silver retention simulation."],
        ["night_blend","Night protection",1.,0.,1.,.01,"Ease the grade and atmospheric overrides back toward the scene after dusk. At 1, midnight retains its original lighting and palette."]
    ]],
    [1, "Local fog  /  Playtest", [
        ["vb_local_fog","Fog density",0.,0.,1.,.01,"Sunlight, moonlight and your flashlight illuminate this bank. Zero clears the bank and leaves weather fog and Low mist alone."],
    ]],
    [1, "Daylight & weather", [
        ["sun","Key light",1.,0.,2.,.01,"Multiplier for the moving sun or moon."],
        ["fill","Ambient fill",1.,0.,2.,.01,"Sky fill for shadowed surfaces."],
        ["sun_heat","Key warmth",0.,-1.,1.,.01,"Temperature of direct lighting."],
        ["specular","Specular",1.,0.,2.,.01,"Control the response of glossy materials."],
        ["sky","Sky luminance",1.,.3,1.5,.01,"Visible sky brightness, independent of the world fill."],
        ["overcast","Cloud cover",0.,-.55,.65,.01,"Shift the density of the existing procedural cloud field."],
        ["vb_cloud_shadow","Cloud shadows",0.,0.,1.,.01,"Soft moving shade on Verbove’s fields and rooftops. Try Barley rise at noon. Cloud cover and Drift speed control the pattern."],
        ["fog","Distance fog",1.,0.,9.,.05,"Scales the scene's existing distance fog."],
        ["fog_tint","Fog coolness",0.,-1.,1.,.01,"Blend the haze toward storm blue or dry ochre."],
        ["mist","Low mist",0.,0.,1.,.01,"Extra mist below the mist ceiling. Weather fog still gathers at dusk and dawn when this is zero."],
        ["mist_height","Mist ceiling",2.,-2.,10.,.1,"World height in meters for ground haze."],
        ["shafts","God rays",0.,0.,1.,.01,"Sunlight and softer moonlight shine through weather fog, Local fog and Low mist. Enable God rays in Graphics. Reduce injury flash can stay on."],
        ["ash","Airborne ash",0.,0.,1.,.01,"World-space motes near the camera, occluded by geometry."],
        ["drift","Drift speed",1.,0.,3.,.05,"Motion of haze, cloud shadows and falling ash."],
    ]],
    [1, "Verbove  /  Streets & growth", [
        ["vb_rain","Wet surfaces",.30,0.,1.,.01,"Darken earth and wheel ruts, dampen barn boards and wet exposed roof sheets."],
        ["vb_road_wear","Road wear",.67,0.,1.,.01,"Break up asphalt shoulders and reveal aggregate."],
        ["vb_verge","Track grass",.64,0.,1.,.01,"Bring grass up between gravel ruts."],
        ["vb_autumn","Dry foliage",.43,0.,1.,.01,"Move the ground and blade colours toward dry straw."],
        ["vb_growth","Grass height",1.,0.,1.5,.01,"Scale the windblown meadows and field crops."],
        ["vb_sway","Grass wind",.73,0.,2.,.01,"Bend grass tips. Respects reduced motion."],
        ["vb_ripples","River ripples",.86,0.,2.,.01,"Change the water normal amplitude."],
        ["vb_reflection","River sheen",.53,0.,1.,.01,"Change the sky tint at a grazing angle."],
        ["vb_windows","Window bounce",1.,0.,2.,.01,"Indirect light from open windows in the shops and church."],
        ["vb_lamps","Street lamps",0.,0.,2.,.01,"Change the remaining street lamps after sundown."]
    ]],
    [1, "Night sky", [
        ["stars","Star strength",1.,0.,1.,.01,"Star visibility on clear nights."],
        ["moon","Moon radius",.024,.01,.12,.001,"Angular radius in radians."]
    ]],
    [1, "Flashlight", [
        ["torch","Intensity",1.,.1,2.,.01,"Affects the real beam without changing charge or switching it on."],
        ["beam_range","Reach  /  m",15.,4.,36.,.5,"Spotlight range."],
        ["cone","Cone angle",33.,12.,60.,.5,"Spotlight half-angle in degrees."],
        ["falloff","Beam falloff",.85,.2,2.,.01,"Distance attenuation of the flashlight."],
        ["edge","Edge softness",1.7,.1,5.,.05,"Attenuation from center to edge of the light cone."],
        ["torch_heat","Beam warmth",0.,-1.,1.,.01,"Tint the flashlight independent of sunlight."],
    ]],
    [2, "Screen space ambient occlusion", [
        ["ao_mode","SSAO method",0,["Depth shader","Godot"],"The depth shader provides sample controls and a matching debug view. Godot uses its own sampling and falloff."],
        ["ao","SSAO strength",0.,0.,2.5,.01,"Darken contact areas using neighboring depth samples."],
        ["radius","Radius  /  m",.65,.08,3.,.01,"World-space sampling radius, capped on screen."],
        ["bias","Horizon bias",.12,.02,.45,.01,"Higher values suppress self-shadowing on flat surfaces."],
        ["reach","Fade distance  /  m",46.,5.,120.,1.,"Cull screen-space occlusion beyond this distance."],
        ["quality","Sample quality",1,["Low  /  8","Medium  /  16","High  /  24"],"Samples per pixel for SSAO, indirect light and defocus."],
        ["contact","Contact shadows",0.,0.,1.,.01,"Trace screen-space shadows toward the main light."],
        ["contact_length","Trace length  /  m",.32,.05,1.5,.01,"Maximum reach of short directional shadow rays."],
        ["bounce","Indirect light",0.,0.,1.5,.01,"Approximate nearby diffuse color bleed from the occlusion taps."],
        ["ssr","Wet reflections",0.,0.,1.,.01,"Experimental screen-space reflections on upward-facing surfaces. Uses depth, not a material roughness mask."],
    ]],
    [2, "Depth of field", [
        ["dof","Blur radius  /  px",0.,0.,18.,.25,"Near and far defocus in render pixels. Zero disables blur."],
        ["af","Focus mode",0,["Manual","Center AF"],"Use a fixed distance or sample the center depth."],
        ["focus","Focus  /  m",5.,.2,100.,.1,"Distance from the camera along its view axis."],
        ["band","Sharp band  /  m",1.5,0.,18.,.1,"Size of the in-focus region on each side of the focal plane."],
        ["near_blur","Foreground blur",.65,0.,1.,.01,"Reduce near blur on hands and weapons."],
        ["far_blur","Background blur",1.,0.,1.,.01,"Strength of blur behind the focus plane."],
    ]],
    [3, "Anti-aliasing & detail", [
        ["msaa","Hardware MSAA",0,["Player","Off","2×","4×","8×"],"Geometry edge smoothing. Player follows graphics settings."],
        ["scale","3D resolution",0,["Player","67%","85%","100%","125%","150%","200%"],"Above 100% uses supersampling. High GPU and memory cost."],
        ["fxaa","Fast AA (FXAA)",0.,0.,1.,.01,"Directional luminance-based edge smoothing after rendering."],
        ["sharp","Sharpen",0.,0.,1.,.01,"Contrast-limited unsharp mask."],
        ["clarity","Clarity",0.,-.75,1.,.01,"Medium-scale edge contrast. Negative values soften detail."],
    ]],
    [3, "Optical effects", [
        ["fringe","Chromatic aberration",0.,0.,8.,.1,"Radial red and blue channel separation in pixels."],
        ["distortion","Lens distortion",0.,-.3,.3,.005,"Barrel or pincushion distortion with automatic edge crop."],
        ["zoom_blur","Radial blur",0.,0.,1.,.01,"Streak the frame toward the optical center."],
        ["motion","Motion blur",0.,0.,1.,.01,"Reproject camera motion from depth. Walk to see it."],
        ["cap","Shutter cap  /  px",14.,2.,40.,1.,"Limit camera motion smear in render pixels."],
        ["vignette","Vignette",0.,0.,1.,.01,"Darken the outer frame."],
        ["opening","Clear radius",.42,0.,.9,.01,"Untouched center of the vignette."],
        ["soft","Feather",.78,.1,1.4,.01,"How gently the vignette falls off."],
    ]],
    [3, "Highlights & glass", [
        ["bloom","Bloom",0.,0.,1.5,.01,"Soft diffusion from bright parts of the frame."],
        ["threshold","Bloom threshold",.62,.15,.98,.01,"Minimum luminance for glow."],
        ["spread","Glow spread",3.2,1.,5.,.1,"Radius of the soft halo."],
        ["halation","Halation",0.,0.,1.,.01,"Warm red fringe around bright edges."],
        ["streak","Anamorphic streaks",0.,0.,1.,.01,"Horizontal light trails from highlights."],
        ["flare","Lens ghosts",0.,0.,1.,.01,"Faint mirrored internal reflections from bright details."],
        ["dirt","Lens dirt",0.,0.,1.,.01,"Irregular smudges illuminated by the glow mask."],
    ]],
    [4, "Film response", [
        ["grain","Film grain",0.,0.,.16,.002,"Fine luminance noise concentrated in the midtones."],
        ["grain_size","Grain size  /  px",1.,1.,4.,.25,"Noise cell size in display pixels."],
        ["grain_rate","Grain rate  /  Hz",18.,0.,30.,1.,"Zero holds a fixed pattern."],
        ["dither","Dithering",0.,0.,1.,.01,"Subtle noise for breaking up smooth color bands."],
        ["fade","Faded print",0.,0.,1.,.01,"Compress dynamic range with a faint green-black floor."],
        ["sepia","Sepia",0.,0.,1.,.01,"Weathered paper and warm monochrome."],
        ["gate","Gate weave",0.,0.,2.,.05,"Simulate projector drift in pixels."],
        ["bars","Framing",0,["Full frame","1.85:1","2.00:1","2.39:1","4:3"],"Mask the scene to a film aspect ratio. HUD remains clear."],
    ]],
    [4, "Analog interference", [
        ["scan","Scanlines",0.,0.,.5,.01,"Fine alternating video lines."],
        ["chroma_bleed","Chroma bleed",0.,0.,1.,.01,"Horizontal color smear without blurring luminance."],
        ["tracking","Tape drift",0.,0.,1.,.01,"Slow horizontal displacement at uneven intervals."],
        ["dust","Print dust",0.,0.,1.,.01,"Sparse flecks on the film plane."],
    ]]
]
const VERBOVE_DEFAULT := "Cold Ash"
const PRESETS := {
    "Original": {},
    VERBOVE_DEFAULT: {
        "saturation":.53,"exposure":.92,"contrast":1.06,"temperature":.035,"tint":-.085,
        "shadow_tint":.21,"highlight_tint":.26,"greens":.39,"wood":.74,"cyan":.38,"bleach":.12,
        "sky":.74,"overcast":.185,"fog":4.5,"fog_tint":-.14,"sun":.58,"fill":1.34,
        "highlights":.38,"lift":.016,"shadows":.20,"ao":.32,"radius":.46,"contact":.16,
        "mist_height":10.,"shafts":.32,"ash":.38,"drift":.85,"vignette":.24,"grain":.01,
        "sharp":.145,"fxaa":.55,"vb_rain":.24,"vb_autumn":.624,"vb_growth":1.25,
        "vb_road_wear":.882,"vb_verge":.822,"vb_reflection":.427
    },
    "Cold Hearth": {"shafts":.36,"saturation":.76,"exposure":.957,"contrast":1.016,"temperature":-.10,"tint":-.056,"shadow_tint":.13,"highlight_tint":.156,"greens":.632,"wood":.696,"sky":.98,"overcast":-.085,"fog":2.43,"fog_tint":-.11,"sun":.62,"fill":1.42,"vignette":.326,"grain":.016,"ao":.27,"radius":.46,"contact":.157,"highlights":.329,"lift":.012,"shadows":.203,"mist_height":10.,"ash":.074,"sharp":.145,"fxaa":.55,"fade":.056,"vb_rain":.584,"vb_autumn":.624,"vb_growth":1.25,"vb_road_wear":.882,"vb_verge":.822,"vb_reflection":.427,"vb_lamps":0.},
    "V1  /  Faded": {"saturation":.9},
    "V2  /  Dimmed": {"saturation":.9,"exposure":.95},
    "V3  /  Contrast": {"saturation":.9,"exposure":.95,"contrast":1.03},
    "Pale Signal": {"saturation":.82,"exposure":.93,"contrast":1.04,"temperature":-.19,"tint":-.11,"shadow_tint":.3,"highlight_tint":.24,"greens":.66,"wood":.77,"sky":.88,"overcast":.19,"fog":1.85,"fog_tint":.26,"sun":.84,"fill":.96,"ao":.84,"vignette":.27,"grain":.018,"sharp":.15,"highlights":.26,"shadows":.12,"bleach":.08,"fringe":.6},
    "Dead Air": {"saturation":.69,"exposure":.88,"contrast":1.1,"temperature":-.28,"tint":-.22,"shadow_tint":.34,"highlight_tint":.27,"greens":.55,"wood":.6,"sky":.74,"overcast":.37,"fog":3.95,"fog_tint":.18,"sun":.55,"fill":.91,"ao":1.09,"vignette":.43,"grain":.03,"highlights":.38,"lift":.014,"shadows":.16,"mist":.35,"ash":.32,"bloom":.15,"fringe":1.1,"sharp":.17,"contact":.25,"fxaa":.43,"fade":.1},
    "Rust Season": {"saturation":.83,"exposure":.97,"contrast":1.065,"temperature":.26,"tint":-.06,"shadow_tint":.35,"highlight_tint":.38,"greens":.22,"cyan":.61,"sky":.8,"fog":2.7,"fog_tint":-.69,"sun_heat":.23,"ao":.93,"vignette":.38,"grain":.026,"ash":.42,"mist":.19,"bloom":.28,"halation":.3,"shafts":.38,"shadows":.15,"fade":.14},
    "Freezing Rain": {"saturation":.64,"contrast":1.09,"temperature":-.47,"shadow_tint":.4,"greens":.66,"sky":.61,"overcast":.5,"fog":5.1,"fog_tint":.78,"sun":.42,"fill":1.04,"ao":1.22,"ssr":.58,"vignette":.34,"mist":.25,"grain":.022,"lift":.012,"sharp":.16,"fxaa":.53,"bloom":.27,"streak":.19,"dirt":.22},
    "Ash Wednesday": {"saturation":.38,"contrast":1.12,"temperature":.09,"shadow_tint":.18,"highlight_tint":.45,"greens":.23,"sky":.82,"overcast":.29,"fog":5.8,"fog_tint":-.27,"sun":.61,"ao":.93,"vignette":.46,"grain":.042,"ash":1.,"drift":1.45,"mist":.54,"bloom":.24,"lift":.02,"bleach":.27,"shafts":.55,"halation":.28,"bars":2},
    "Night Watch": {"night_blend":0.,"saturation":.72,"temperature":-.28,"shadow_tint":.38,"highlight_tint":.36,"wood":.66,"torch":.8,"beam_range":19.,"torch_heat":.26,"fog":2.45,"ao":.76,"vignette":.34,"grain":.018,"bloom":.48,"threshold":.46,"halation":.27,"dirt":.32,"stars":.67,"moon":.043,"shadows":.17,"fringe":.8},
    "Evidence Tape": {"night_blend":.25,"saturation":.42,"contrast":1.07,"temperature":-.14,"tint":-.42,"vignette":.48,"grain":.065,"grain_size":1.5,"scan":.19,"tracking":.23,"chroma_bleed":.56,"distortion":.09,"fringe":2.6,"fade":.22,"dust":.23,"bars":4,"bloom":.28,"threshold":.46,"gate":.55},
}
const MOTION_KEYS := ["motion","zoom_blur","tracking","gate","grain_rate","drift"]
const FLASH_KEYS := ["flare","streak","halation","meter","dust"]

static func defaults() -> Dictionary:
    var values := {}
    for group in GROUPS:
        for spec in group[2]:
            values[spec[0]] = spec[2]
    return values

static func preset(label: String) -> Dictionary:
    var values := defaults()
    values.merge(PRESETS.get(label,{}),true)
    return values

static func encode(values: Dictionary, details := {}) -> String:
    return JSON.stringify({"ashfall_post":VERSION,"settings":values,"frame":details},"  ",true)

static func decode(source: String) -> Dictionary:
    if source.is_empty() or source.length()>65536:
        return {}
    var json := JSON.new()
    if json.parse(source)!=OK: return {}
    var data: Variant = json.data
    if not data is Dictionary or data.get("ashfall_post")!=VERSION or not data.get("settings") is Dictionary:
        return {}
    var values := defaults()
    var count := 0
    for group in GROUPS:
        for spec in group[2]:
            var key: String = spec[0]
            if not data.settings.has(key):
                continue
            var value: Variant = data.settings[key]
            if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(value)):
                return {}
            if spec[3] is Array:
                if int(value)!=value or value<0 or value>=spec[3].size():
                    return {}
                values[key] = int(value)
            else:
                if value<spec[3] or value>spec[4]:
                    return {}
                values[key] = float(value)
            count += 1
    return values if count>0 else {}
