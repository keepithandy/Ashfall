# MP-06 Woodland V5 — Ecology and biodiversity

Staged only. V1–V4 exact revision 4e002ca passed workflow 48876125772. This pass preserves accepted positions, existing tree collision, grass, night light and audio/hearing.

## Reference-led tree profiles
Ohio DNR species guides inform the artistic silhouettes: white oak for broad lobed foliage and wider lower crown; sugar maple for pointed lobes and denser mid-crown; river birch for narrower silhouette, muted peeling-bark-inspired horizontal marks and preferential creek proximity; eastern white pine for tapered conifer sprays. Local trees choose species from a deterministic position/identity field. Existing background and countryside batches choose a representative species, not new per-tree batch splits. Near geometry has distinct leaf outlines; distant tiers preserve approximate width and pigment rather than individual leaf shape. The bark is a stylized shader on existing licensed textures, not scanned birch. Existing age variants and root positions remain. Species are compressed artistic representations, not mature real-world heights or a verified botanical census.

References:
- Ohio DNR White Oak: https://ohiodnr.gov/discover-and-learn/plants-trees/broad-leaf-trees/white-oak-quercus-alba
- Ohio DNR Sugar Maple: https://ohiodnr.gov/discover-and-learn/plants-trees/broad-leaf-trees/sugar-maple-acer-saccharum
- Ohio DNR River Birch: https://ohiodnr.gov/discover-and-learn/plants-trees/broad-leaf-trees/river-birch-betula-nigra
- Ohio DNR Eastern White Pine: https://ohiodnr.gov/discover-and-learn/plants-trees/needle-like-leaves/white-pine-pinus-strobus
- Ohio DNR Native Plant Lists: https://ohiodnr.gov/discover-and-learn/safety-conservation/about-ODNR/nature-preserves/Documents/native-plants-lists

## Regeneration and forest floor
Two original variants of each sapling, fungi cluster, low woodland flower and decaying stump join the five existing forest-floor categories. These are static visual details, not growth simulation, seasonal progression, forage/edibility or harvest mechanics. The live level opts into V5; legacy V2 source survey retains its original distribution. V5 substitutes selected floor candidates using a deterministic habitat/position field. Damp or shaded pockets favor fungi; moderately open woodland favors young growth and flowers. Stumps suggest past treefall without removing living trees. The same clearance, terrain seating, spacing, 12 objects per 48m cell and 960 total budget apply. Fungi/flowers are generic artistic models, not exact species identifications. No separate ecology scatter or added collision.

## Acceptance
V1–V4 strict tests retained. V2 geometry test covers the expanded floor library; V5 checks regional selection, species cache and LOD surfaces, bark material, ecology kind totals, route masks, density budgets and deterministic repeatability. Review scene uses species variants and new floor assets. CI does not establish realistic appearance, actual FPS, acoustic quality or botanically accurate forest composition. Additional mesh cache variants may increase memory; Windows inspection and profiling are pending. No merge authorization.
