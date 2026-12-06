# Residential finishes / pass 02

Twelve original 2K Poly Haven CC0 maps: albedo, OpenGL normal, roughness and ambient occlusion for each of three sets. Source pixels are unmodified. [receipt.json](receipt.json) records provider MD5, SHA-256, byte lengths, source URLs, authors and measured tile dimensions.

| Set | Authors | Physical tile | Application |
| --- | --- | --- | --- |
| [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall) | Amal Kumar | 2 m | Interior skim and residential painted render; localized grade wear |
| [Factory Wall](https://polyhaven.com/a/factory_wall) | Rob Tuytel | 3 m | Intact painted metal roofs; modeled trapezoid ribs match seven pitches per tile |
| [Wood Table 001](https://polyhaven.com/a/wood_table_001) | Dimitrios Savva, photography; Rico Cilliers, processing | 1.5 m | Natural furniture timber and subtle grain beneath opaque painted joinery |

All maps have explicit 3D mipmapped imports. Natural timber and plaster use all four maps; opaque painted joinery uses albedo grain, roughness and AO. Its normal map is retained with the source set. Two older homes retain the existing rusty iron set, modeled at a finer corrugation pitch.

Verify the immutable acquisition receipt offline from the project root:

```powershell
python tools/acquire_crossroads_materials.py --pack architecture --output assets/materials/architecture --verify
```

The receipt retains its staging label `candidate`. Implementation and rendered evidence are recorded in [the production report](../../../docs/PRODUCTION_ASSET_OVERHAUL.md).
