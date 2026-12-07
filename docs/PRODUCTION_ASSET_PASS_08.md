# Crossroads vehicle bodies

The existing Crossroads scene now builds seven refitted parked vehicles. The two saloons have a separate boot, four doors and rectangular lamp clusters. The two hatchbacks have a shorter rear deck, a steeper tail and round front lamps. The delivery van has a high cargo body with sliding-door tracks, rear doors and a separate driving compartment. Crowned panels, fitted window frames, wheel openings and curved bumpers follow each profile. Period references informed the silhouettes. [Saloon reference](https://www.skoda-storyboard.com/en/models/20-million-reasons-celebrate/attachment/skoda-105-l/) · [Hatchback design reference](https://www.media.stellantis.com/em-en/fiat/press/panda-design-story-1) · [Commercial vehicle reference](https://www.skoda-storyboard.com/en/classic-cars/skoda-cars-reporting-for-duty/)

The tractor has rolled rear mudguards, axle housings, a tapered bonnet, a pressed canopy and fitted steps. The workshop flatbed has separate front wings, a curved bonnet, pressed wheels and a visible bench, dash and steering wheel through its split windscreen. Its open plank bed remains in place.

## Windows playtest checks

| Check | Observed result |
| --- | --- |
| Vehicle fit against `6bb7683` | All seven world transforms, 28 wheel centres and seven collision shapes matched. |
| Meshes | The geometry suite inspected 43,868 triangles, including the fitted vehicle panels and tyre clearance. The seven vehicles together went from 182 to 149 visible mesh instances and from 254,142 to 313,274 triangles. |
| Launch and lighting | Headless import, all 67 script parses, the 39-scene library, rendered intro and entry on `0.3.0-playtest.1`, and the sky probe passed. |
| Player controller | The 258.4 m Blue Sill loop and continuous 504 m extraction route completed. The Crossroads suite passed. |
| Progress and threat | The ledger passed 1,732 assertions, persistent condition passed 103, and the monster suite passed 54. |

The mesh totals count scene geometry and its instances. Camera-level frame timing for the vehicle refit and matched screenshots remain open. The optional audio pack was absent. [Validation summary](production-assets/pass-08/validation.json) · [Baseline measurements](production-assets/pass-08/validation/p08-vehicle-baseline.json) · [Refit measurements](production-assets/pass-08/validation/p08-vehicle-refit.json) · [Tested source hashes](production-assets/pass-08/tested-files.json)
