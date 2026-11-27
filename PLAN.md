# KinetBridge — implementation plan v0.2

**Project name: KinetBridge (not trademark-cleared).** Goal: revive Kinect v2 using a Linux-first, open-source spatial SDK and demonstrate it with a web-based interactive floor/wall arcade. Not a drop-in binary or behavioral replacement for Microsoft's SDK. All targets are proposed until measured. Physical sensor availability expected Monday, November 30, 2026; new cable may not fix the fault.

## Product boundaries
- SDK: raw RGB, depth, IR, registration, diagnostics; depth plane/contacts; body, hand, face, gestures, masks, audio direction/beamforming; capability-driven APIs.
- Studio: local web UI with device health, frame previews, overlays, point clouds, calibration profiles, event inspector, performance and replay controls. Label simulated data prominently.
- Arcade: local browser kiosk, game SDK, parent control (session timer, select game, stop), projector profiles, floor/wall games. No cloud accounts or recording required.
- Non-goals for v0.1: Windows SDK ABI, multi-camera fusion, custom ML training, facial identity, distributed inference, firmware changes, app store, public internet service, arbitrary third-party plugin execution.

## Architecture decisions
Use a monorepo, one local process for orchestration/API and a native capture binding. Develop and simulate on the existing CasaContainers Linux VM (verify distribution, resources and toolchain; no new VM required). Target Linux Ubuntu 24.04 LTS bare metal on a spare OptiPlex 3070 Micro (i5, 16 GB assumed from inventory; confirm CPU/GPU/ports). Windows 11 is secondary with official Kinect SDK as optional reference adapter, or libfreenect2 where validated. Avoid hypervisor USB passthrough for primary capture. C++17/CMake/pybind11 wrap only needed libfreenect2 functions; test build and packaging before committing to binding. Python 3.12 + uv, FastAPI, NumPy, SciPy, OpenCV, MediaPipe Tasks, ALSA/PipeWire; TS/Vite, Phaser, Three.js only for 3D views; pytest, Vitest, Playwright; GitHub Actions; systemd native service. Pin exact versions after smoke testing. Use Python 3.11 or supported alternative if wheels/builds fail; document ADR. CPU first, test available GPU pipelines later. Optional Docker for game catalog/management after local MVP; no network dependency for play. Suggested Apache-2.0 project license subject to dependency/model review; keep notices.

```text
Kinect v2 -> native capture (libfreenect2) -> frame hub -> processors -> event hub -> WS/REST -> Studio / game SDK / arcade
USB audio -> ALSA/PipeWire -> audio processors -----------^
Synthetic/replay adapters -> frame hub ------------------^
Windows SDK reference adapter (optional, later) ---------^
```

### Repository
```
AGENTS.md  PLAN.md  BACKLOG.md  STATUS.md  README.md
native/kinect2/               # capture, ownership, binding, CMake
src/spatial/sensors/          # interfaces, synthetic, replay, Kinect adapter
src/spatial/frames/           # timestamps, buffers, registration, units
src/spatial/processing/      # depth, pose, hands, face, segmentation, gestures, audio
src/spatial/calibration/     # planes, homographies, profiles
src/spatial/api/             # REST, WS, auth/config, health
packages/js-sdk/             # TS client, browser input adapter
apps/studio/                 # live debug UI
apps/arcade/                 # kiosk, game loader, parent controls
apps/arcade/games/           # pond, bubbles, piano, stomp, lava, wall targets
schemas/                     # JSON Schema and binary frame protocol
fixtures/                    # synthetic or license-cleared recordings only
scripts/                     # bootstrap, diagnostics, benchmarks
tests/                     # unit, integration, replay, hardware (opt-in)
docs/adr/  docs/runbooks/  deploy/systemd/  .github/workflows/
```

## Data contracts
Sensor lifecycle: discover/open/start/stop/close, capabilities, calibration, health; optional streams selected on demand. A frame bundle contains sensor ID, sequence, monotonic capture time ns, optional device time, dimensions, format, intrinsics/extrinsics reference, depth units and valid mask. RGB and depth may arrive asynchronously; bounded synchronization with documented max skew (start at 33 ms), drop stale frames rather than accumulating. Preserve native depth conventions at adapter boundary, normalize meters inside engine. Camera coordinate convention explicitly document handedness (x right, y down, z forward); surface frame has local axes in meters; projector frame normalized x/y [0,1], top-left. Never conflate MediaPipe hip-centered world coordinates with absolute camera coordinates. Carry confidence, quality and validity flags; null missing joints.

REST proposed: GET /v1/health, /v1/devices, /v1/capabilities, /v1/metrics, /v1/calibration/profiles; POST /v1/calibration/profiles, /v1/session/start, /v1/session/stop; PATCH /v1/modules. WS /v1/events (subscribe by topic), optional /v1/frames (binary previews, capped rate). Version schemas and negotiate capabilities. Example event:
```
{"v":1,"type":"surface.contact.start","seq":42,"capture_ns":123456789,"sensor_id":"kinect-0","track_id":null,"contact_id":"c1","surface_id":"floor","position":{"u":0.42,"v":0.68},"confidence":0.8,"source":"depth_occupancy","quality":"estimated"}
```
JSON for low-bandwidth events, not raw frames. Binary image payloads with explicit metadata, depth uint16 millimeters plus validity conventions; JPEG RGB previews at low rate. Keep capture and inference on local machine. For perspective, raw 1080p RGB8 at 30 fps ~187 MB/s, 512x424 depth16 at 30 fps ~13 MB/s; avoid copying/streaming full data to every browser. Queue max 1-3 frames, per-client throttling and disconnect slow consumers. Separate contact IDs from person IDs. Expose actual observed capabilities rather than promising all streams. Loopback by default; optional LAN UI behind auth and origin validation, no public exposure. No arbitrary remote execution or upload of executable games.

## Algorithms and verification
- Depth: filter invalid values, temporal smoothing, calibrated camera intrinsics, unproject points to meters, fit floor/wall plane via RANSAC on empty scene, reject outliers; maintain confidence and freeze baseline during occupancy. Use plane distance, ROI and connected components, hysteresis/debounce; produce approximate projected occupancy/contact events. Overhead occlusion can hide feet: do not claim true foot contact from silhouettes; use oblique sensor or front-facing joint tracking for accurate foot contacts. Start with occupancy games (pond/bubbles). Test synthetic flat/tilted planes, noise, occlusion and invalid values.
- Calibration: display projected 4+ non-collinear targets, identify matching surface locations from registered camera or manual selection, fit homography on planar floor/wall with outlier rejection, store camera pose/ROI/resolution/profile ID and error; validate independent targets, not training points. Different mount orientations need independent calibration. Projector-only movement invalidates mapping unless repeatable. Calibrate with safe stationary setup, no overhead mounting before compatibility and mechanical safety review.
- Pose: MediaPipe Tasks live/video mode, 33 landmarks, configurable pose count; convert RGB pixel positions using registration and robust local depth neighborhood to camera-space joints. Account for color-depth occlusion, missing/conflicting depths, timestamps and child/overhead limitations; avoid filling invalid depth with false precision. Compare reference SDK separately if available. Persistent player IDs with position/IoU association and gating; handle crossing, re-entry, timeouts, confidence; no biometric identity.
- Masks: MediaPipe segmentation or per-pose mask plus depth gating; define background/unknown; overlapping players require explicit uncertainty. Optional output.
- Hands: 21-landmark hand pipeline, handedness, open/closed/pinch/point; gesture classifier plus confidence, hysteresis and cooldown. Associate hands to players by geometry; report unknown if ambiguous. Dynamic swipe/raise/jump uses time series, velocity/direction and state machine, with tests for negative examples. Face: landmarks and blendshapes on demand; no emotion inference or face recognition. Test distance, motion blur and occlusion, avoid default face capture.
- Audio: inventory ALSA devices/channels, verify independent synchronized channels and channel layout before claiming array support; mono fallback. Measure sample rate, clipping, SNR, latency. Only then prototype GCC-PHAT/TDOA and beamforming with known mic geometry, synthetic delayed signals and known-angle loudspeaker tests. Do not redistribute firmware or bypass driver controls. Audio never recorded by default.

## Before Monday (Nov 27–29)
1. Bootstrap repo, ADRs, dependency matrix, threat model, CI and tests. Build native library in isolated Linux environment even without sensor.
2. Define schemas, sensor lifecycle, simulator and deterministic replay. Synthetic plane, moving blobs, hand/body events, dropped frames/disconnects. Use deterministic seeds, no private video. Separate simulated inference events from actual model output.
3. Build API and JS SDK, capability negotiation, frame preview, event viewer and health metrics; Studio displays source type clearly.
4. Implement plane/occupancy and calibration math; tests with synthetic camera geometry. Build browser-only mouse/touch fallback for game development. Build first pond or bubble game, local kiosk and timer.
5. Prepare hardware runbook and `doctor`, `capture-smoke`, `benchmark` commands; scripts fail clearly when device absent. Spike MediaPipe with licensed or synthetic assets; prepare optional audio and model pipeline stubs. Do not mark hardware integration done.

## Monday hardware gate
Use direct USB 3.x port, no hub/extension initially. Change only one variable at a time: new cable with existing power adapter, then other known-good port, then approved replacement adapter. Record model, adapter specs, OS/kernel, controller and cable. Do not open or modify mains-powered equipment. On Linux: `lsusb`, `lsusb -t` (look for 5000M on sensor data path), `lspci -nnk`, `journalctl -k -b` (or approved `dmesg`), `arecord -l`, `arecord -L`. Use upstream build and Protonect sample before custom code; compare CPU and available GL/OpenCL pipelines. Capture 5 min depth, 5 min RGB, 30 min combined RGB+IR+depth, repeat reconnect 5 times, then 2-hour soak. Record actual fps/dropouts/skew/errors/CPU/RAM/temp, log USB resets. If failing, stop repeated retries; verify power/port on second physical host, use official Windows SDK verifier plus actual sample streams (not verifier alone), identify if adapter/cable/sensor/controller. Don't blame software or buy blindly. Start with bare metal; no permanent driver swaps without approval. Hardware gate passes only with sustained real streams. If blocked, keep simulator work going and log unresolved device failure.

## Performance & acceptance gates (proposed targets)
- Capture: 30 min combined stream, no unexpected device resets; average >=27 fps per active depth/RGB stream where native mode supports 30, <2% unexpected frame gaps (document counting), 2-hour soak before release. Recover cleanly after five unplug/replug trials; target <10s once USB re-enumerates.
- Calibration: independent target median error <=5 cm, p95 <=10 cm over intended area; record distance/mount/lighting. Occupancy on/off: >=95% success across 100 controlled trials, false activations <=5 per 10 min empty scene. Exact foot-contact precision a separate metric.
- Interaction: capture-to-browser event p95 <=100ms, game frame rate >=55 fps at target resolution where practical. Measure actual motion-to-photon using high-speed video separately; not equivalent to event timestamp latency. Full ML features may run slower; pose target 15 fps for 1–2 people, raw capture independent. Record CPU/RAM and thermals on OptiPlex; no sustained memory growth beyond agreed baseline after warmup.
- Tracking: evaluate one/two people in intended lighting and viewing angle, report precision/recall, missing frames, track ID swaps, gesture confusion matrix, 20+ trials per gesture/negative class. Targets >=90% precision/recall for selected gestures under documented conditions, not parity claims. Test adult volunteers first; no recording children by default.
- Audio: verify channel count/sync before DOA; proposed median angular error <=15 degrees in quiet known-angle setup, publish room/noise caveats.
- Security: localhost default, validate schema and payload limits, auth for LAN management, no telemetry, no stored frames by default, dependency/license scan, no secrets. Test malformed data, reconnect, slow clients and permission errors. CI mock/replay is not real-device certification.

## Release milestones
M0 weekend: simulator + API + diagnostic UI + first game in CI. M1 Monday onward: real capture, registration, diagnostic evidence and reliable hardware; if not, hardware blocker. M2: calibrated floor arcade v0.1 (2–3 games, timer, health, installer). M3: body tracking/masks/IDs/depth fusion and floor/wall profiles; M4: hands, static/dynamic gestures, wall target game. M5: face landmarks/expressions, audio capture and conditional array features. M6: hardening, reference benchmark, docs, versioned packages, contributor guide and release. M7 optional: additional sensors, Windows adapter, catalog, Home Assistant, custom gesture editor. Rough planning ranges: floor MVP 1–3 weeks after stable hardware, expanded tracking 3–8 weeks, broad robust SDK 2–4+ months of iteration; not promises. No release claims without real hardware test evidence.

## Deployment and safety
CasaContainers is the development host only; do not modify its running services, Docker socket, networks, firewall, mounts or system packages. Bind dev servers to loopback and use SSH port forwarding for UI access. Dedicated OptiPlex runs sensor service and Chromium kiosk, physically connected Kinect/projector. If centralizing later, CasaContainers hosts game assets/admin config only; local gameplay still works offline. Projector rated for chosen orientation, secured to structural mounting with rated hardware and safety cable; keep cables out of play area, no strobe games or unsafe floor obstacles. Parent stop control always available. Never present estimated contact as safety-critical tracking.

## References for agent due diligence
- libfreenect2 https://github.com/OpenKinect/libfreenect2 and https://openkinect.github.io/libfreenect2/ — hardware and registration; USB3 required, VM caveats.
- MediaPipe https://developers.google.com/edge/mediapipe/solutions/setup_python ; https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker ; https://developers.google.com/edge/mediapipe/solutions/vision/gesture_recognizer ; https://developers.google.com/edge/mediapipe/solutions/vision/face_landmarker — APIs/model semantics.
- Audio research https://github.com/BenGWeeks/openkinect-v2 and https://github.com/Athoz8/kinecam — community leads only, inspect code/licenses/test claims; do not blindly execute installers.
- OpenCV https://docs.opencv.org/ — calibration/geometry. Phaser https://phaser.io/ — game engine.

## Engineering workflow
Codex owns planning, implementation, tests and integration. Claude Code is an independent read-only reviewer through the repository skill; see AGENTS.md and docs/REVIEW-POLICY.md. Required design and implementation reviews are tracked separately from test outcomes. The initial milestone is synthetic end-to-end behavior, not hardware parity.
