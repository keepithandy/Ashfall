> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads hillside playtest

The loop starts at South Road arrival, passes the village stop, climbs around the shoulder to Blue Sill, and goes through its working yard to East Back Track. Follow the lane downhill to the existing southern junction to return. South White’s pale roof is the landmark across the slope. The twelve houses keep their original positions on the map. Blue Sill alone has a new foundation elevation.

Before the pass, the nearly straight approach faced a row of houses and yards at much the same height. From the back track, their roofs sat on the same field horizon. The new shoulder hides Blue Sill’s entrance from South Road while leaving its green roof visible. The road curves around the low side, and the western swale falls away toward arrival. Blue Sill sits level on a narrow bench with a shallow fall through the working yard. The ground rises again past the rear fence, where the farm lane serves the higher side of the plot.

Vlkolínec informed the relationship between the lane, low drainage line and long yards. Its level house foundations and the field boundaries across the higher meadows guided the cut around Blue Sill. The house, fences, garden and yard props use Ashfall’s existing assets. [Village plan, p. 22](https://www.ruzomberok.sk/wp-content/uploads/2024/10/Manazmentovy-plan-2022-2031-pre-lokalitu-UNESCO-Vlkolinec.pdf#page=22) · [Terraced meadows, Fig. 5](https://www.mdpi.com/2071-1050/13/4/2227#fig5)

| Measured in Godot | Result |
| --- | --- |
| Blue Sill foundation datum | 1.12 m before, 5.70 m after, a rise of **4.58 m** |
| Return viewpoint to South Road arrival | **7.40 m** of relief, from 8.40 m on the lane to 1.00 m at arrival |
| Highest sampled grades | South Road **10.1%**, East Back Track **17.6%**, Blue Sill gate to door **4.3%**, rear footpath **21.4%** |
| Low side drainage | The swale falls from 2.15 m to 0.98 m over the sampled southbound stretch |

**Comparisons** are from the same scene at 1280 × 720 in neutral daylight and the shipped night lighting. The approach and entrance keep their horizontal camera positions. The return camera follows the realigned lane **41.4 m west** at the same north/south station and looks toward the same South Road area. Eye height is 1.66 m above the ground in all twelve renders. The flashlight is on for the night entrance in both revisions. [Approach](production-assets/hillside/approach.png) · [Entrance](production-assets/hillside/entrance.png) · [Downhill return](production-assets/hillside/return.png) · [Camera positions and hashes](production-assets/hillside/cameras.json)

**Checks run** in Godot 4.7.2 on Windows include import and script parsing, rendered intro/startup, sky, the 39-scene library, and the full Crossroads smoke suite. The smoke suite walked both affected house approaches, all twelve residences, the safehouse and the 504 m extraction route. Ledger, recovery/condition and monster checks passed 1,732, 103 and 54 assertions respectively. A separate rendered run entered through the normal intro and completed the 258 m loop through 33 checkpoints using the player controller with the monster enabled and an isolated save. It checked the strips against the collision terrain and returned to arrival. [Validation logs](production-assets/hillside/validation/)
