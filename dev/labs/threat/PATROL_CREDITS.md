# NPC model Walks — field patrol

The walking lab uses the fitted human and the project's existing rifle. The rifle is a visual prop. The [shared hand grips](../../../docs/HAND_GRIPS.md) drive both hands. The transfer, cameras, sling and hearing exercise run only in this lab.

- **1–6** select idle, walk, patrol, hurry, run and sprint. **P** brakes or resumes. Leave him idle to watch him scan, shift his footing, adjust equipment and occasionally take a smoke break.
- **I** requests a small stance change. **K** resets his support grip or tugs the strap if the rifle is slung.
- **X** requests the smoking sequence. He secures the rifle, lights up, watches the area for 20 seconds after ignition, discards the cigarette, stamps it out and returns to the selected carry. The cigarette disappears as soon as the boot lands. Press **X** again for an early finish. Moving or reacting to a noise takes priority over finishing the gesture.
- **Z** toggles the action camera. It follows the cigarette from the light to the boot. All three idle shortcuts first let a moving patrol come to a stop.
- **C** slings or unslings the rifle at any pace. Press it again during the reach to reverse. The right hand closes behind the shoulder before the rifle leaves the back. The left hand supports the rifle while the right moves to the stock.
- **V** cycles through a grip close-up, the patrol’s eye-level view looking down and the previous orbit view.
- **B** toggles the face camera. Tap **Q** or **E** to check the patrol’s left or right. Hold to keep watching that point while it is still in front of him. Release to finish the look.
- **H** plays a gravel footstep, alternating sides. The patrol looks, brakes, steps around, checks the area and resumes his previous pace with the same carry. If he stays at his post, he checks the spot once more.
- **F** toggles footsteps, clothing and equipment sounds, including the lighter and the stamping step. These start off.
- **T** cycles through treadmill, figure eight and free walk. Use the arrow keys in free walk. **R** toggles turn practice. Walk and patrol include a stationary pivot. Hurry, run and sprint take two moving corners and two costly reversals per lap. Try **6** then **R** or change directions quickly in free walk. The gold ring marks the command, the trail follows actual travel and the readout shows peak overshoot. **G** hides the floor guides. **F1** hides the interface and the trail.
- **S** slows the motion. **Space** pauses and **N** advances a single physics step. **M** compares the proxy at the same point in the stride.

## Movement reference

The stride curves were fitted by measuring the [CMU Graphics Lab Motion Capture Database](https://mocap.cs.cmu.edu/) walking and running trials [16_15, 16_35 and 16_45](https://mocap.cs.cmu.edu/search.php?subjectnumber=16). Data collection was supported by NSF grant 0196217. The review used [Bruce Hahne's BVH conversions](https://github.com/una-dinosauria/cmu-mocap). The lab computes poses from travel, speed and contact state. There are no raw capture files in the project.

The [motion notes](MOVEMENT_NOTES.md) cover the running measurements, standing balance, gaze priorities and checks to run after changing a rig.

## Source credits

The following models and textures are by **Mindfront (Sweden)** under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Retrieved from the [MakeHuman Community asset packs](https://static.makehumancommunity.org/assets/assetpacks/index.html).

- [Tactical Vest Male](https://www.makehumancommunity.org/node/848) from [Equipment 03](https://static.makehumancommunity.org/assets/assetpacks/equipment03.html)
- [Knitted Sweater 01](https://www.makehumancommunity.org/node/660) from [Shirts 02](https://static.makehumancommunity.org/assets/assetpacks/shirts02.html)
- [Shoes Biker Boots Male](https://www.makehumancommunity.org/node/624) from [Shoes 03](https://static.makehumancommunity.org/assets/assetpacks/shoes03.html)
- [Patrol Cap](https://www.makehumancommunity.org/node/841) from [Hats 03](https://static.makehumancommunity.org/assets/assetpacks/hats03.html)

The clothing was fitted, recolored, resampled, rebound to the walking rig and combined with the character. The cap, boot soles and vest were reshaped. The original authors do not endorse this adaptation.

[Cortu Johnstone's cargo pants](https://static.makehumancommunity.org/assets/assetpacks/pants01.html) are CC0. The trousers were subdivided, reshaped at the knees, tapered into the boots and recolored.

[MakeHuman Community MPFB base mesh, targets and weights](https://github.com/makehumancommunity/mpfb2/tree/master/src/mpfb/data) are [CC0](https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.ASSETS.md). Skin, eyes, hair, lashes and brows are from the [CC0 MakeHuman system collection](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html). The head and hands were fitted to the motion rig. The two MPFB eye closure targets were combined to animate the eyelids and lashes. The fingers were rigged individually. The sweater was subdivided, reweighted across the shoulder and elbow, and finished with knit cuffs. The grip poses, belt and pouch were made for this project.

## Sounds

The boot sounds use [footstep-concrete.wav by swuing](https://freesound.org/people/swuing/sounds/38873/) under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) from C-Dogs SDL. The gravel cue is by Ali_6868. Cloth and belt sounds are from Kenney’s RPG Audio. The lighter uses a switch by rubberduck. These last three collections are CC0. Playback varies the pitch, gain and position. [Full field audio credits](../../../assets/audio/field_foley/CREDITS.txt).

## Runtime

The walking scene reads materials, skin binds and the joint hierarchy from `field_patrol.res`. Its separate `patrol_idle_fit.res` contains the walking geometry with adjusted boot weights and facial shapes. The fitted `patrol_vest.res` uses the same skeleton. The cigarette, lighter, ember and smoke are created in this scene. The field patrol shares the articulated rig’s boot transforms, including heel and toe roll. The torso, head and arms also respond to the selected carry and sound cue. The source character faces negative Z in metres. The rig has 17 body joints, 30 finger joints, ten fingertip markers, six sleeve joints and two eye pivots. Each eye turns around a sphere fitted to its mesh. The Blink, Draw and Exhale shapes control the eyelids and mouth. The motion clock drives both the legs and the reversible carry.
