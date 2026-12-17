# HIW Living Avatar

## Current implementation

HIW is one Flutter application. MainShell hosts AvatarScreen as its fifth tab. The mobile lobby uses the existing Thermion Flutter 0.8 and Filament renderer, Blender 5.3 and MakeHuman/MPFB. The active bundled files are assets/avatars/male.glb and female.glb. An existing downloaded pack can take priority. HIW_3D_Avatars/lobby contains the working Blender sources, mobile exports, previews, validation reports and character and animation manifests.

The earlier V1 exports and source files remain in HIW_3D_Avatars/mobile and source. V1 used 39,018 and 37,516 triangles, 53 bones and 12 clips. The original fifth tab mixed the model with six wellness cards. V1 expressions included closed-mouth smiles and blinks, and several customization fields only affected the illustrated fallback. The preceding experimental V2 pair is retained in HIW_3D_Avatars/v2. The current lobby is derived from that pair.

## Files and behavior

- lib/screens/avatar_screen.dart presents Adam or Eve, Health, Energy and Stamina, camera controls, appearance, settings and Gaming World. The insights button opens the wellness details, lifestyle preview and timeline. Gaming World is still a placeholder.
- lib/avatar/living/avatar_viewer.dart handles animation selection, delayed facial layering during native crossfades, reward reactions, lifecycle and the supported controls for earlier packs.
- lib/avatar/living/avatar_stage.dart handles the orbit, drag response, pinch framing, material factors, proportions, hair and clothing shape keys. Native touch input uses a single camera driver. The damped response controls hair morphs separately from the head joint. Neutral facial clips retain their own blinks.
- lib/avatar/living/avatar_models.dart and avatar_customization_sheet.dart expose the current choices. avatar_customization_store.dart persists them in the existing SharedPreferences record. avatar_asset_manager.dart resolves bundled and optional downloaded content.
- lib/avatar/avatar_store.dart queues the most recent visual reward until the avatar is visible. A reaction never grants points. The existing food and hydration screens invoke the authoritative scoring methods.
- HIW_3D_Avatars/scripts/lobby.py creates the character edits and motion cues in Blender using v2_motion.py. v2_export.py in lobby mode packages the selected runtime objects with v2_face.py. lobby_check.py reimports the GLBs. lobby_demo.py renders a paired turntable. The V2 source contains the original MPFB base and hidden geometry.
- test/avatar_lifestyle_engine_test.dart, test/avatar_lobby_test.dart and HIW_3D_Avatars/scripts/v2_filament_test.dart cover bundle structure, state and native animation behavior.

## Gameplay data

AvatarLogic and the Hive-backed AvatarStore are authoritative. The food screen checks for confirmed food before Push To Avatar and clears the selection after applying the result. A healthy meal contributes 3.2 Health. The first two weekly junk entries have zero penalty and subsequent entries subtract 2. Each meal contributes 3.85 Energy. Dinner or a time from 20:30 onward qualifies for the daily bonus. Distances from the personalized target of up to 200 and 400 kcal award 10 and 5 points respectively. Larger distances subtract 5. The store gates this bonus by date. A successful water log contributes 1 Stamina. Limits are 100 for each score. The daily stamina preview and weekly counters use the existing Hive metadata. These are gameplay values. The separate lifestyle engine derives movement states from actual logs and optional quick entries.

## Asset and animation inventory

| Character | Triangles | Joints | GLB bytes |
| --- | ---: | ---: | ---: |
| Adam | 34,712 | 54 | 17,814,188 |
| Eve | 33,280 | 54 | 19,908,564 |

Each export has 43 clips. The animation manifest records channel counts and durations.

- V1 body clips include Idle, Breathing, Walking, Jogging, Stretching, High_Energy, Low_Energy, Recovery, Celebration and Relaxed.
- Earlier V2 includes Idle_Settle, Idle_Observe and Idle_Unwind. The facial layers include Blink, Smile_Blink, Face_Attentive, Face_Neutral, Face_Smile, Face_Serious, Face_Frustrated, Face_Tired, Face_Happy and Face_Relaxed.
- New lobby clips include Idle_Neutral, Idle_Breathing, Idle_WeightShift_Left, Idle_WeightShift_Right, Idle_Look_Left, Idle_Look_Right, Idle_Look_Around, Idle_Head_Tilt, Idle_Hand_Adjustment, Idle_Finger_Movement, Idle_Wrist_Adjustment, Idle_Shoulder_Relax, Idle_Neck_Stretch, Idle_Relaxed, Idle_Smile, Idle_Blink, Idle_Double_Blink, Reaction_Food, Reaction_Water and Reaction_Celebration.

The default kit is a separate skinned training top, joggers and shoes. The current wardrobe uses fit changes and garment tints on these pieces. The extended formal, nightwear and accessory collections remain future wardrobe work. There is one mobile mesh resolution per character. Changes in renderer quality do not replace the mesh. The camera uses the standardized unit-cube scale. Manual appearances for a downloaded pack depend on its meshes and materials.

## Validation and scope

The fresh Blender imports exercised the 17 new skeletal clips at 24 fps, sampled hand clearance at 12-frame intervals and checked eye occlusion on designated facial frames. Peak foot drift was 0.151 mm for Adam and 0.265 mm for Eve. See Adam.json and Eve.json for per-clip values. The original turntable predates the Eve revision. Real device FPS, memory and touch feel require device testing.

Eve's December revision keeps the original ponytail and updates the facial cage, shirt, joggers, standing poses and gait. The new portrait and orthographic renders are in lobby/previews/Eve-fit.png. The final GLB matched the original hair geometry, normals, UVs, texture, joints and skin weights. The vertical variation in planted ankle height was below 0.002 mm in the sampled walking and jogging cycles. Both end poses matched the start. These are in-place clips, so the stance foot travels horizontally.

To rebuild, start with the original lobby.py authoring step and its Eve-authored.blend intermediate. Run scripts/lobby_polish.py in Blender, then scripts/v2_export.py with arguments Eve lobby linked original-hair. Run scripts/lobby_check.py with Eve linked for geometry and motion checks or Eve linked preview for renders. Update assets/avatars/female.glb from the checked export. The app retains package ID `com.valtooy.hiw` and the local debug signing configuration.

Sixteen automated tests passed across `test/avatar_lifestyle_engine_test.dart`, `HIW_3D_Avatars/scripts/v2_filament_test.dart` and `test/avatar_lobby_test.dart`. The Filament test uses its headless NOOP backend. The fifth-tab widget test suspends the native surface, uses in-memory Hive boxes and checks the three scores, one-time reactions and wardrobe layout. Android rendering and device FPS remain unverified.

## Roadmap

V3 introduces individually loadable rooms and outdoor spaces. V3.5 adds optional routine synchronization. V4 covers exercise demonstrations. V5 expands the gaming world. V6 explores personalization and companion features.
