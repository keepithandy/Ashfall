> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — Village destinations

This pass adds five nonresidential, walkable locations without modifying the existing homes, sky, grass palette, road geometry or other maps.

## Locations

- Village General Store: eastern village roadside, center (18,95), 10 x 8 m. Framed display glazing, masonry facade, raised concrete floor, pitched corrugated-texture roof, counter cabinetry, three stock racks, six open slatted produce crates, packing station and cartons. A 1.8 m open entrance and broad central aisle remain available for exploration.
- Agricultural Depot: western back-country track, center (-66,65), 12 x 10 m. Timber exterior with battens, 3.2 m open loading entrance, two stock racks, eight stackable crates, repair bench and timber pallets. Wide central loading aisle.

Each footprint samples the existing terrain to set a continuous foundation; collision-matched ramps link all five entrances to terrain-following gravel approaches. Two vegetation passes exclude building and approach envelopes. Indoor audio applies to all five buildings using existing recorded ambience and stone footsteps. No working economy, inventory, interactive doors, loot or extraction content is added.

## Acceptance

Startup smoke checks five destinations, five entrance ramps, six shelves, nineteen crates, one truck, one repair bay, three utility cabinets and two equipment racks. Exterior camera captures supplement localized first-person walks into and out of both buildings with the existing player controller, grounded-floor checks, indoor/outdoor sound zones and interior captures. Review actual screenshots for roof joins, texture scale, sign legibility, material brightness, floor contact, daylight and visual composition. Verify actual Windows performance. This is an authored environment candidate, not a rendered art sign-off. Existing main remains preserved pending engine checks. No new external dependencies or shared material edits.


## Expansion follow-up

- Motor Repair Workshop: eastern roadside, (20,-20), 12 x 10 m. Wide open repair bay, overhead door housing and guides, workbench with vise, tool cabinet with individual drawer fronts and handles, stock rack and three crates. A static 4.35 m utility flatbed truck is parked off the central walking aisle. It uses tapered and chamfered sheet-metal sections, a raked glazed cab, seals, mirrors, four toroidal tires with hubs and lugs, radiator grille, headlamps, bumpers and an open timber cargo bed. It is not drivable and its collision is a conservative envelope.
- Village Utility Station: eastern roadside, (18,-83), 6 x 6 m. Masonry envelope, weatherproof facade vents, three detailed switchgear cabinets, conduit and a terrain-following three-sided rail-and-picket enclosure. The front remains accessible. Equipment is static scenery and does not simulate live electrical service.
- Farm Equipment Shed: western agricultural track, (-66,92), 8 x 6 m. Timber cladding, vertical battens, loading entrance, two dedicated tool racks containing six long-handled agricultural tools and two storage crates.
- All five destinations now have roof drainage details, fascia/corner finishes and purpose-specific facade details. The general store gains an awning; the repair shop gains upper vents and the utility station gains service vents. Three eastern roadside channel gaps preserve new approaches.

## Scope and evidence

Total authored nonresidential floor footprint: 404 square metres (80 + 120 + 120 + 36 + 48). Existing twelve residences, recent sky/grass palette, player controls and other maps are unchanged. The five new exterior camera targets and five controller-driven entrance/exit checks are acceptance requirements, not successful results. No external asset was added. Some buildings reuse the same pitched roof construction and require visual review for repetition, material scale and silhouette. Vehicles are authored geometry with no simulation or art sign-off. This candidate remains on its feature branch pending validation.

## Commercial identity and roof refinement

All five destinations receive a dedicated EverydayLife composition. The general store has a mechanical cash register with twenty keys, display and cash drawer, eighteen sealed food tins and twelve capped bottles. The depot receives six shaped, woven-surface sacks on its existing pallets. The workshop gains a pump oil can and three modeled ring spanners on the existing bench. The utility station has three panel legends; the equipment shed has a coiled hose. Each destination has one mounted notice with purpose-specific text. These are static world objects, not collectible inventory or evidence of an established narrative event.

Five roof silhouettes use purpose-specific ridge rises, ten continuous corrugated metal sheets and collision decks. The depot gains a separate static two-wheel agricultural trailer with modeled wheels and hubs, timber deck and sideboards, axle supports and a grounded parking stand. Its reserved footprint is excluded from the local vegetation passes. The trailer and truck have simplified collision envelopes; neither is drivable. No new external asset dependency.

Acceptance adds exact generation-count checks for the new dressings, thirty shelf goods, six sacks, four bench equipment pieces, five notice boards, fourteen legends, one trailer and ten roof sheets. The existing five location walks require an EverydayLife node per location; the startup receipt adds a trailer view. These checks do not establish visual quality. Inspect actual playtest views for repeated construction, roof seams, material contrast, ground contacts, text legibility and any clipping. Earlier revision b094b23 passed asset import, script checks and visible startup; that result does not automatically validate this follow-up.

## Physical navigation and public spaces

Four grounded directional signposts carry six double-faced route panels: the south and north junctions identify the western cart track and eastern farm lane; the western track has separate farm supply and equipment shed signs. A sheltered public notice board at (11.5,35) carries a north-up diagram derived from the actual three road polylines, twelve residence coordinates and all five destination coordinates. Its A–E key names the five destinations; an ordinary farm collection notice adds everyday context without inventing an extraction objective. Twelve numbered enamel plates are attached to existing mailboxes. No HUD markers or additional map changes are introduced.

Vegetation clearance reserves the physical sign footprints. New posts and board have terrain-matched anchors and collision; the board is off the carriageway. Startup acceptance checks exact wayfinding counts and records three additional exterior screenshots. The traversal audit checks terrain alignment, collision bodies, the main road centerline and house-address counts. Actual sign readability and the route choices players make still require human playtesting.
