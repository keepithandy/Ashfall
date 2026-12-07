# Crossroads woodland floor and understory

The woodland ferns now grow from uneven rosettes with arching fronds and separate leaflets. The ditch plants have narrow folded blades, browned tips and raised seed heads. Two shared meshes for each plant let adjacent groups vary their silhouettes. The existing ground material now blends in leaf litter beneath the living tree stands and fades into the meadow beyond the crowns. [Wood fern reference](https://www.rhs.org.uk/plants/114462/dryopteris-filix-mas/details) · [Ditch sedge reference](https://flora-east-anglia.bsbi.org/_templates/sedgegroup_group4D.html)

| Windows Godot check | Observed result |
| --- | --- |
| Existing placements | All 201 tree transforms and recorded trunk collider bounds matched. All 64 fern and sedge groups kept their original positions. |
| Plant geometry | Across those groups, batches fell from 145 to 64 and triangle instances fell from 537,648 to 300,980. The geometry suite checked winding, height and shared meshes. |
| Woodland floor | The ground mask covered 194 tree centres above half strength and read zero at all seven sampled road centres. At fixed lighting, the rendered ground probe measured a 0.168 mean luminance difference under a canopy and zero at the sampled road position. |
| Launch and play | Headless import, 68 script parses, the 39-scene library, intro, rendered startup, sky, storage, monster, hillside walk and the continuous 504 m extraction check passed. |

The neutral-light probe measures the surface material in isolation. Plant counts cover the entire scene. Matched screenshots and a fresh gameplay timing comparison remain open. [Validation summary](production-assets/pass-09/validation.json) · [Tested source hashes](production-assets/pass-09/tested-files.json)
