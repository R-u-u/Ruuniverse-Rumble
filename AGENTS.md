# Development guidelines

- Read DESIGN.md before editing. Work on the approved milestone only. Consult the creative director before adding systems or making major creative choices. Keep examples neutral and replaceable.
- Use Godot 4 and GDScript. Prefer small scripts, descriptive names, typed state and simple built-in controls. Explain changes and testing in plain language.
- Keep roster and ability definitions in data/. Treat them as immutable. Keep current combat state in combat/ and rendering and input in ui/. Never branch combat logic on a character name or roster index.
- Keep simulation deterministic and independent of rendering, wall time and scene nodes. Prefer one battle clock, bounded UI updates and event-driven logging. Avoid per-character processing loops and unnecessary dependencies.
- Update DESIGN.md when rules or controls change. Add regression checks for changed behavior. Run the headless tests and launch smoke check documented there. Inspect output for script errors even on a successful exit. Report unverified behavior.
- Exclude generated .godot caches and local exports from source distributions.
