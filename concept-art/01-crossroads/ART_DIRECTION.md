# Crossroads art direction

Build the village around recognizable houses, natural materials and a readable route home. Picture an ordinary rural place that has gone quiet recently. Keep the most visible wear where rain runs, boots scrape and paint is touched.

## Palette and materials

These colors are starting references. Judge them together under the level's lighting from player eye height.

| Reference | Use |
| --- | --- |
| Weathered timber `#777064` | Fences, porch boards and older trim. Let end grain and exposed surfaces fade more. |
| Damp asphalt `#4D4D49` | A dark road with broken reflections in puddles. Keep the shoulder visibly distinct. |
| Porch blue `#536C79` | A subdued landmark color. Keep the porch readable by shape as well as color. |
| Faded ochre `#9C8053` | Secondary house landmark near the ledger. Use it locally. |
| Chalk white `#C7C3B4` | Stake tips and muster gate stripes. Reserve the strongest exterior value contrast for these cues. |
| Wet grass `#555B3D` | Squeeze growth into road edges, fence bases and sheltered corners. Break up density near routes. |

## Environment cues

- Favor cool, broad outdoor light. Keep fog in the middle and far distance so road edges and gates remain visible up close.
- Limit each porch or yard to a few signs of use. A chair near the door, stacked firewood under cover and a coat by the kitchen entry each imply a routine.
- Keep standing buildings structurally believable. Use roof drip lines, splash marks near grade and worn steps to tell the weathering story.
- Carry the road edge through gravel, dirt and grass in uneven bands. Leave clear gaps at route turns and openings in fences.

## First art pass in Godot

Start from the [field briefing](../../scripts/expedition/run.gd). The current errand is to recover the dispatch ledger beside the ochre house and return it to the striped muster gate.

1. Capture at eye height from the spawn. Confirm the road, first blue porch and first staked turn are easy to pick out on foot.
2. Follow the stakes through the eastern yards. Check that real openings read as exits before the player reaches them, with clear silhouettes against the grass and fence.
3. Inspect one house from its doorway. Make the traversable floor and the rear doorway readable in natural light before adding more clutter.
4. Walk back with the ledger in poor visibility. Check the direction to the muster gate and whether its stripes and posts identify the return point without relying on a light.

Compare the four captures against the [concept board](crossroads-concept-board.png). Save later reviews beside the existing [Godot reference](reference/godot-blue-sill.png). Treat late autumn, fog density and the board's exact gate design as choices to test.
