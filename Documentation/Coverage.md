# Coverage against Cubism Native Framework 5-r.5

The public surface is Swift. The API is independent of the C++ Framework. The comparison binary is a separate macOS tool.

| Area | Implemented | Open verification or difference |
|---|---|---|
| Model | Local model3 manifest, MOC consistency and alignment, parameters, limits, keys, repeat, parts, groups, layout, display names, user data, hit meshes | Model loading is for trusted assets. Some optional metadata and malformed asset cases remain untested. |
| Motion | Linear, stepped, inverse stepped and Bézier curves, duration, loop, fades, priority, reservations, start/stop, event delivery, expression blending | [Boundary tests](Parity.md) cover 168 scenarios and 54 clips. Arbitrary seeking and callback reentrancy remain unverified. |
| Effects | Periodic and randomized blinks, breathing, accelerated gaze, XY terms, acceleration bindings, custom mouth groups, linked poses and pose reset | Random sequences and exact look and pose trajectories remain unverified. |
| Physics | Fixed and variable time steps, single-pass stabilization, weighted propagation between chains, interpolation, wind, gravity, reset and per-strand inspection | All compared parameter values identical in 20 traces. This does not cover arbitrary rigs. |
| Scheduling | Configurable built-in order and inclusion, custom callbacks by phase and priority, saved parameters | Removing a stage also skips its attached callbacks. |
| Metal | Triple buffering, soft masks, inversion, culling, mesh and part overrides, classic and extended blends, nested offscreen groups, configurable readable mask grid and texture fallback | Grid packing differs from the reference. [All 82 blend modes](Parity.md) passed within one channel unit. GPU loss and cross-device migration remain unverified. |
| Views | SwiftUI, AppKit and UIKit wrappers, display link, target time, lower frame-rate option, synchronous snapshots | Simulator uses the texture path. On-device iOS performance, long-run UI pacing, every accessibility setting and multi-display switching have not been measured for the package. |

The macOS integration test exercises nine models when both fixture environment variables are supplied. Simulator tests create a UIKit view and a SwiftUI hosting controller and draw Hiyori into an offscreen texture. They do not measure visible frame cadence. The original Lilt app uses a different integration and has not been replaced.

No official-model assets, MotionSync engine, microphone capture, audio playback, or app-specific permissions are part of this package. MotionSync is a separate SDK. Native Framework backends for other graphics APIs and its C++ container utilities are not shipped.

## Header inventory

All 100 Native Framework 5-r.5 headers (.hpp) are grouped below. These are source-level findings, not a method-by-method conformance certification. The rendering benchmark does not exercise the Swift animation timeline.

### src (9)

ModelAsset retains the original manifest and referenced data, accepts a custom reader, and decodes combined parameter IDs. StandardID lists the default strings. ModelAllocator controls the aligned MOC and model blocks. Core logging accepts a process-wide C callback. The Swift runtime uses automatic lifetime management instead of Framework startup and shutdown.

`CubismCdiJson`, `CubismDefaultParameterId`, `CubismFramework`, `CubismFrameworkConfig`, `CubismJsonHolder`, `CubismModelSettingJson`, `ICubismAllocator`, `ICubismModelSetting`, `Live2DCubismCore`.

### Effect (4)

Blink supports fixed or randomized intervals. GazeTracker accelerates and brakes as it approaches the target. Pose fading limits background visibility and propagates linked opacities. resetPose restores the initial selection.

`CubismBreath`, `CubismEyeBlink`, `CubismLook`, `CubismPose`.

### Utilities (11)

Swift strings, dictionaries, Codable and SIMD cover these uses. No C++ container or ID manager ABI is exposed.

`CubismId`, `CubismIdManager`, `CubismBasicType`, `csmMap`, `csmRectF`, `csmString`, `csmVector`, `csmVectorSort`, `CubismDebug`, `CubismJson`, `CubismString`.

### Math (6)

Custom projection matrices, inverse coordinate conversion, model layout and bounded zoom about a focus are available. Pan bounds are expressed in normalized coordinates.

`CubismMath`, `CubismMatrix44`, `CubismModelMatrix`, `CubismTargetPoint`, `CubismVector2`, `CubismViewMatrix`.

### Model (6)

MOC validation and version, Core version, parameter type, repeat and culling overrides, hierarchy, offscreen ownership, masks, texture index, flags and owned mesh data are exposed. Back-face culling can be set separately on group composites. Acceleration is supplied by the host.

`CubismMoc`, `CubismModel`, `CubismModelMultiplyAndScreenColor`, `CubismModelUserData`, `CubismModelUserDataJson`, `CubismUserModel`.

### Motion (19)

Playback IDs, state, priority, callbacks, seeking, pause, start offsets, loop interpolation, loop fades, track fades, effect IDs and expression weights are exposed. Metadata counts are validated when present. The scheduler supports reordering or disabling stages. See [motion comparisons](Parity.md) for loop timing and interrupted crossfades. Event ordering between concurrent clips remains unverified.

`ACubismMotion`, `CubismBreathUpdater`, `CubismExpressionMotion`, `CubismExpressionMotionManager`, `CubismExpressionUpdater`, `CubismEyeBlinkUpdater`, `CubismLipSyncUpdater`, `CubismLookUpdater`, `CubismMotion`, `CubismMotionInternal`, `CubismMotionJson`, `CubismMotionManager`, `CubismMotionQueueEntry`, `CubismMotionQueueManager`, `CubismPhysicsUpdater`, `CubismPoseUpdater`, `CubismUpdateScheduler`, `ICubismUpdater`, `IParameterProvider`.

### Physics (3)

Without a positive FPS the solver uses the input delta. The solver interpolates external input separately from per-tick inter-chain state. Inspect with strand(at:). See [physics verification](Physics.md).

`CubismPhysics`, `CubismPhysicsInternal`, `CubismPhysicsJson`.

### Rendering (12)

The automatic Apple GPU path uses tile memory. configureMaskAtlas selects a readable R8 or R16Float texture with configurable columns and side length. This is a single-channel grid, with one cell per distinct drawable mask list or masked group. The reference packs channels differently. The precision toggle controls numeric storage. The automatic tile path already operates at full target resolution. Viewports, texture rebinding, tint, target release and recreation on another device are exposed. Recreate views and rebind custom textures, mesh styles and mask settings when changing devices.

`CubismClippingManager`, `CubismRenderer`, `ICubismOffscreenManager`, `ICubismOffscreenRenderTarget`, `CubismCommandBuffer_Metal`, `CubismDeviceInfo_Metal`, `CubismOffscreenManager_Metal`, `CubismOffscreenRenderTarget_Metal`, `CubismRenderTarget_Metal`, `CubismRenderer_Metal`, `CubismShader_Metal`, `csmBlendMode`.

### Other backends (30)

Absent. Direct3D, Vulkan and OpenGL are not part of this Metal package.

`CubismDeviceInfo_D3D11`, `CubismNativeInclude_D3D11`, `CubismOffscreenManager_D3D11`, `CubismOffscreenRenderTarget_D3D11`, `CubismOffscreenSurface_D3D11`, `CubismRenderState_D3D11`, `CubismRenderTarget_D3D11`, `CubismRenderer_D3D11`, `CubismShader_D3D11`, `CubismType_D3D11`, `CubismDeviceInfo_D3D9`, `CubismNativeInclude_D3D9`, `CubismOffscreenManager_D3D9`, `CubismOffscreenRenderTarget_D3D9`, `CubismRenderState_D3D9`, `CubismRenderTarget_D3D9`, `CubismRenderer_D3D9`, `CubismShader_D3D9`, `CubismType_D3D9`, `CubismOffscreenManager_OpenGLES2`, `CubismOffscreenRenderTarget_OpenGLES2`, `CubismRenderTarget_OpenGLES2`, `CubismRenderer_OpenGLES2`, `CubismShader_OpenGLES2`, `CubismClass_Vulkan`, `CubismDeviceInfo_Vulkan`, `CubismOffscreenManager_Vulkan`, `CubismOffscreenRenderTarget_Vulkan`, `CubismRenderTarget_Vulkan`, `CubismRenderer_Vulkan`.
