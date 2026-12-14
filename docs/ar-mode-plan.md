# Optional location-based AR mode

## Product shape

AR is a separate optional way to visit a campaign area, not a replacement for the camera-based settlement game. The player can walk through a safe public space while nearby fictional infected and supplies are anchored to the locally generated or bundled map. The same survivor, inventory, health, faction, and campaign rules apply in both views.

The first playable experiment should use a small, explicitly selected outdoor test area. It should not direct players to roads, private property, unsafe terrain, or a real-world emergency. Combat is represented by on-screen aiming and touch input; the game must not encourage real weapons or physical contact. Camera frames are rendered live and never recorded or uploaded by default.

## Technical approach

- Keep AR behind an `IARSession` adapter in the Android client. A native Godot Android plugin can own camera permission, ARCore session lifecycle, tracking state, camera background, and pose updates. The C++ simulation receives bounded local-space movement/aim commands on fixed ticks; it receives no camera objects, raw GPS, or wall-clock values.
- Reuse the versioned, cached map chunk and seed for the campaign. Convert the player pose to a local world coordinate in the client. Do not send a GPS trail to saves, analytics, or the simulation server.
- Start with ordinary local AR tracking and a safe manual calibration/placement step. Add geospatial anchoring only if tests show the experience needs stable world-fixed placement across sessions. ARCore Geospatial support is device-specific and needs runtime compatibility and VPS availability checks. Its geospatial mode requires precise location and internet; coarse-only location is insufficient. Keep that permission separate from the existing optional coarse location used to choose map data. [ARCore setup](https://developers.google.com/ar/develop/java/geospatial/enable) · [Geospatial quickstart](https://developers.google.com/ar/develop/java/geospatial/quickstart)
- Do not assume desktop Godot XR support solves phone AR. Godot's documented XR support is primarily headset/OpenXR oriented; validate the Android plugin path with a small camera-and-pose spike before committing to a renderer or engine integration. [Godot 4.5 feature matrix](https://docs.godotengine.org/en/4.5/about/list_of_features.html)
- AR must degrade cleanly: unsupported device, camera denial, no tracking, low GPS accuracy, missing VPS, poor lighting, or lost network all return to the normal map view without damaging the campaign.

## Delivery gates

1. Verify ARCore availability, permission flow, thermal cost, camera background rendering, and sensor pose on several reference Android devices.
2. Demonstrate stable placement of one static marker in a controlled outdoor test area. Do not add walking combat yet.
3. Connect pose to the same map coordinate frame used by the current-city converter, with a manual recenter option and drift bounds.
4. Add one survivor and one inert infected target with touch aiming; validate frame time, battery, heat, accessibility, and physical-safety copy.
5. Add campaign interactions only after generated real-world chunks are navigable and local saves can serialize their stable map reference.

AR is not required for the offline campaign, map generation, or any future online account. Keep it opt-in and platform-specific.
