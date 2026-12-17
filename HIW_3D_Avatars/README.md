# HIW 3D avatars

Adam and Eve are editable adult characters for the HIW avatar screen. Open the Blender files in `source/` for authoring and load the self-contained GLBs in `mobile/` for runtime playback. The `previews/` folder contains front, side and back studio renders from the reimported mobile files, plus viewport checkpoints from the build.

| Character | Dressed A-pose height | Triangles | GLB size (decimal MB) | Skeleton | Clips |
| --- | ---: | ---: | ---: | ---: | ---: |
| Adam | 1.78 m | 39,018 | 11.88 | 53 joints | 12 |
| Eve | 1.65 m | 37,516 | 12.24 | 53 joints | 12 |

Each character has nine skinned meshes. The body, eyes, brows, lashes, teeth, hair, training tee, joggers and trainers can be selected individually. The shirt and joggers share a UV-painted material with a garment normal map. Both characters have light warm-brown skin, a 2048 × 2048 photographic skin-color atlas, a 1024 × 1024 skin-detail normal map, and brown eyes. Adam's jaw and upper-lip stubble are painted into his skin texture. All textures are embedded.

## Editing in Blender

The visible character is the fitted, weighted version used for export. The disabled object named **Adam MPFB Base** or **Eve MPFB Base** retains the full body, helper geometry and original MPFB proportions. The visible body omits skin covered by the outfit. A different outfit may require rebuilding that surface from the master.

Open [the two-character facial review](previews/HIW_Facial_Playback.blend) and press Space over the timeline to play the five-second performance. Frame 1 is neutral, frame 65 shows the soft smile and frame 80 shows both pairs of lids closed during the smile. The review links the two individual character files in the adjacent `source` directory. A [five-second video](previews/smile_blink.mp4) shows the same performance from the reimported mobile exports.

The individual sources open at frame 1 in a neutral A-pose with the **Smile_Blink** facial track enabled. Shape-key NLA tracks on the body and matching facial meshes animate lids, lashes and expression. Mute the face tracks on those meshes for manual posing. Select the skeleton in the NLA Editor to enable a body motion track. Finger bones are available for hand posing.

## Controls for the revamped screen

The manifest gives the exact GLB node names, per-mesh target order, clip names and lengths, measurements, binary sizes and hashes. Use the model's own runtime morph target indices. An expression on the body can have a matching target on lashes, brows or teeth, and body sliders can have matching targets on the clothing. Apply each named weight to every mesh exposing it.

- The four presentation presets are **Normal**, **Smile**, **Serious** and **Frustrated**. Normal is the neutral face with every expression weight at zero. For each of the other presets, set its named weight to 1 on every matching mesh. All four have closed lips. Compare the exported faces in the [portrait sheet](previews/expressions.png).
- Additional expression controls are **Blink_Left**, **Blink_Right**, **Eyes_Closed**, **Tired**, **Relaxed**, **Happy** and **Brow_Raise**. Use either the combined eye closure or the individual blinks for a given pose.
- Appearance controls are **Body_Weight**, **Muscle_Mass**, **Waist_Size**, **Shoulder_Width**, **Arm_Size**, **Leg_Size** and **Chest_Size**. Each runs from its authored base at 0 to the fitted variation at 1. Preserve user-selected appearance when a lifestyle state changes.
- Motion clips are **Idle**, **Breathing**, **Walking**, **Jogging**, **Stretching**, **High_Energy**, **Low_Energy**, **Recovery**, **Celebration** and **Relaxed**. They are authored in place at 24 fps. Crossfade between clips in the renderer. Translate the avatar separately for movement through a scene.
- **Blink** and **Smile_Blink** are separate five-second facial clips. Each character blinks twice. Smile_Blink also eases into and out of a closed-lip smile. Play one facial clip alongside a skeletal motion. Core glTF weight channels sample a whole morph vector per animated mesh. If the screen has customized body or expression sliders, merge the animated `Eyes_Closed` and, for Smile_Blink, `Smile` values into the user's current weights each frame.

| Illustrative lifestyle state | Clip | Expression |
| --- | --- | --- |
| HIGH_ENERGY | High_Energy | Smile 0.45 |
| LOW_ENERGY | Low_Energy | Tired 0.50 |
| BALANCED | Breathing | Neutral |
| ACTIVE | Jogging | Happy 0.25 |
| RECOVERY | Recovery | Relaxed 0.65 |

These are presentation presets. Keep medical assessments and body-shape inference out of the state mapping. When connecting the redesigned Flutter screen, declare the selected GLB paths as Flutter assets and load one character at a time. The renderer needs glTF 2.0 skins, morph targets, skeletal animation, metallic-roughness materials and hair transparency. Apply facial weights separately from skeletal clips.

## Validation and limits

Each final GLB was imported into an empty Blender scene. The binary and the imported geometry were checked for embedded textures, UVs, finite coordinates, triangle counts, bone weights, named shape keys and playable actions. Each single morph was evaluated at weight 1. Each motion was sampled at seven times and its mesh deformation and loop endpoint difference were measured. The manifest records these measurements, skin-to-garment intersection counts, and a walking test with all seven body controls at 0.35. Contact counts cover the shirt and trousers against the visible body. They do not cover every combination of sliders, garments and blended actions.

Both exports had zero degenerate triangles. The visible body had zero intersections with the shirt or joggers in the rest pose, at each individual body slider maximum, in the sampled frames of every clip, and in the sampled walking cycle with all seven body sliders at 0.35.

For Normal, Smile, Serious and Frustrated, the reimported upper and lower lip margins had zero measured positive vertical gap. Each preset also passed a frontal visibility check using 1,539 rays across the mouth. None reached the teeth before the face surface. The expression portraits use CPU rendering.

For each exported facial clip, 121 frames were compared to the authored weights on every affected facial mesh. Frontal ray tests covered each eye with a 69 × 43 grid and the teeth with an 81 × 39 grid. Both eyes were visible in the neutral frame, fully covered at the tested peak blink and visible after reopening. No sampled ray reached the teeth before the facial surface in the tested frames. Per-character results are in the manifest.

The front, side and back previews use the neutral A-pose. The supplied mobile models use one level of detail. Android and iOS frame time, memory, transparency sorting and playback in the HIW Flutter renderer require on-device testing during screen integration.

## Rebuilding

The supplied build used Blender 5.3.1, MPFB 2.0.18 and the official MakeHuman CC0 system assets. The finished models open with their embedded textures. Rebuilding from the original parametric assets requires MPFB and the unpacked system pack.

Set `HIW_MH_ASSETS` to the directory containing the pack's `skins`, `clothes`, `eyes` and `hair` folders. Set `HIW_AVATAR_OUTPUT` to a new output directory. Run `scripts/build.py` inside a fresh Blender session with MPFB enabled and a 3D viewport available. This produces the isolated scene libraries and GLBs. The `source` mode in `scripts/studio.py` gives each isolated library a standard Blender workspace. Its `previews` mode renders the clean GLB from all three angles in a separate background Blender process.

Run `blender -b --factory-startup --python scripts/face_review.py -- workspace` from this package to rebuild the linked close-up scene. The `render` mode reimports both GLBs, verifies their facial tracks, renders the portrait frames on CPU and encodes the five-second video using FFmpeg.

Asset provenance is in [ASSET_LICENSES.md](ASSET_LICENSES.md). Export and round-trip measurements are in [avatar_manifest.json](avatar_manifest.json).

