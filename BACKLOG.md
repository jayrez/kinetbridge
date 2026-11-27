# Ordered backlog

Status: READY = no external blocker; WAIT = dependency or hardware. All items initially unimplemented. Each issue must satisfy AGENTS.md evidence rules. Codex is the sole implementation owner; optional native Codex subagents may handle non-overlapping work under its control. Claude never edits. Apply review gates in docs/REVIEW-POLICY.md.

| ID | Priority | Dependencies | Deliverable / acceptance |
|---|---|---|---|
| G00 | P0 | none | Verify both CLIs, actual nested Claude smoke, independent plan review, document decisions and blockers |
| A01 | P0 | G00 | Repo scaffold, ADRs, CI, lint/type/test scripts, clean bootstrap |
| A02 | P0 | G00 | Dependency spike: native build, Python/ML compatibility, licenses and pinned versions |
| A03 | P0 | A01 | Versioned frame/event schemas, units, capabilities, lifecycle contract; schema tests |
| A04 | P0 | A03 | Deterministic synthetic adapter with noise, drop, reconnect, plane, blobs; no hardware required |
| A05 | P0 | A03 | Replay format/adapter, timing controls, license and privacy policy; round-trip tests |
| A06 | P0 | A03,A04 | Bounded frame hub and processing registry; concurrency/backpressure tests |
| A07 | P0 | A06 | REST/WS health/events/preview, reconnect and rate limits; local security tests |
| A08 | P0 | A07 | TS SDK, typed subscriptions and mock input adapter; browser tests |
| A09 | P0 | A07 | Studio device, depth/RGB/IR panels, event inspector, metrics; source labels |
| A10 | P0 | A03,A04 | Plane estimation and surface occupancy, confidence/debounce; synthetic geometry tests |
| A11 | P0 | A10 | Calibration transforms/profiles, synthetic targets, independent error measurement |
| A12 | P0 | A08 | Phaser arcade shell, game manifest, touch/mouse fallback, timer and stop |
| A13 | P0 | A08,A10,A12 | Pond or Bubble Pop using simulated surface events; end-to-end test |
| A14 | P0 | A02 | Native capture wrapper builds without device; lifetime/ownership tests where possible |
| A15 | P0 | A01 | Doctor/benchmark scripts and physical hardware runbook; no-device error tested |
| H01 | P0 | cable, A15 | USB/power gate: Protonect real streams, 30 min combined, reconnect and soak evidence |
| H02 | P0 | H01,A14,A06 | Real adapter capture, registration and timestamps; fps/error evidence |
| H03 | P0 | H02,A11 | Calibrate actual floor, independent target errors, physical occupancy tests |
| H04 | P0 | H03,A13 | Floor arcade real hardware; motion-to-photon and browser benchmarks |
| B01 | P1 | A02,A06 | Pose spike with licensed fixtures and confidence; measured inference cost |
| B02 | P1 | B01,H02 | Absolute depth fusion and joints; occlusion tests and known-target errors |
| B03 | P1 | B02 | Persistent player tracks, masks, crossing/re-entry tests |
| B04 | P1 | A02,A06 | Hand landmarks and static gestures on permitted fixtures; confusion matrix |
| B05 | P1 | B02,B04 | Associate hands/players and dynamic gestures, cooldown; physical validation |
| B06 | P1 | H03 | Wall calibration/profile and floor contact limitations; wall game target demo |
| B07 | P1 | H04 | Piano, Bug Stomp, session controls, local kiosk and systemd installer |
| C01 | P2 | A02,A06 | Face landmarks/blendshapes optional; no identity features |
| C02 | P2 | H01 | ALSA device enumeration, channel independence/sync verification; mono fallback |
| C03 | P2 | C02 | Synthetic audio delay tests and physical angle benchmark; DOA/beamforming only if channels viable |
| C04 | P2 | B03,B05 | Gesture configuration/schema, record metrics, document supported conditions |
| R01 | P1 | H04,B07 | MVP release gate, security/licensing/accessibility/docs, install/uninstall |
| R02 | P2 | B03,B05,B06,C01,C02 | Expanded SDK release; publish capability matrix, hardware benchmarks, limitations; C03 optional if blocked |
| F01 | P3 | R02 | Windows adapter/reference comparison; separate environment |
| F02 | P3 | R02 | Additional sensors, multi-device, central catalog, Home Assistant integration |

Weekend ready queue: G00 first, then A01/A02, then A03–A15 along dependency paths; B01/B04/C01 fixture spikes once ready. H tasks are blocked until hardware arrives and streams pass. Never mark H tasks done from simulated tests. If G00 reviewer access is blocked, Codex may do explicitly provisional low-risk scaffold/synthetic tasks; do not close required review gates or merge/release until resolved.
