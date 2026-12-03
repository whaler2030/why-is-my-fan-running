# Native app instructions

- Build a real macOS companion using the user's selected 奶油风扇精灵 direction. Keep cream/sage clay artwork, a stationary face and separately rotating blades.
- Use public read-only Mach/libproc APIs for local CPU, memory and process information. Keep all data on this Mac. Do not control hardware fans or request administrator privileges.
- CPU percentages in application rankings use the whole machine's logical-core capacity, matching the overall 0–100% scale. Group helper processes by their outermost application bundle.
- Keep sampling off the main actor, update every two seconds, and render continuous rotation with Core Animation rather than per-frame SwiftUI updates.
- Build and launch the actual .app, verify UI interactions, and record measured CPU/memory overhead. Keep the earlier browser prototype intact.
- No automatic login item, system installation or network service is part of this first native version.
- Support four user-requested skins: original cream/sage, silver/blue, pixel worker, and wool felt. Switch both character layers and panel palette, persist the selection, and keep the face stationary in every skin. Match the two earlier concept images rather than substituting recolors. Use nearest-neighbor filtering for pixel artwork.
- Approved felt appearance: pillowy needle-felt wool, loose curling fibers around the silhouette, powder blue/butter yellow/mint/peach. Public reference: `../docs/images/felt-concept.png`. Preserve fuzzy face alpha edges; avoid hard circular masking, cord piping and prominent blanket stitching. Felt v2 has an opaque wool rear well, so render its housing below the rotor. Private material photos and older iteration archives may exist in local `design/` but are not included in the public repository.
