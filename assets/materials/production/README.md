# Production surfaces / pass 01

Fifteen 2K maps from four Poly Haven CC0 sets. Asphalt uses fixed roughness. See [receipt.json](receipt.json) for authors, physical dimensions, exact download URLs, byte lengths, provider MD5 and SHA-256. Source pixels are unmodified. Shader color adjustments do not alter source files.

Run the offline verification from the project root.

```powershell
python tools/acquire_crossroads_materials.py --output assets/materials/production --verify
```

The acquisition receipt retains its staging label `candidate`; application and actual visual/engine evidence are recorded in [the production report](../../../docs/PRODUCTION_ASSET_OVERHAUL.md). Floor and ground shaders use 2 m tiles; bark uses 1 m; asphalt uses 2.1 m and keeps the existing dry-road glare guard. The committed import files explicitly enable mipmaps and 3D compression, including OpenGL normal-map imports.
