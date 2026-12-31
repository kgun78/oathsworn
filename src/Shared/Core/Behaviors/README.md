# Attack Behaviors (`Shared/Core/Behaviors/`)
**Intent:** Engine-free strategies for *how* an enemy attacks. *Where* it hits comes from a telegraph shape.

- `TelegraphedStrikeBehavior.luau` — places a telegraph, winds up, then hits everything inside it. Works with any shape.

A new behavior implements `begin`, `stepWindup` and `isHit`, and is registered by name in `Server/Enemies/ContentLoader.luau`.
