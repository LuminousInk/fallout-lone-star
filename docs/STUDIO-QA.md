# Studio QA | 17 December 2026

Local solo play in Studio as DiegoDZ, from e8ea600 on t3/overnight-integration. Only the disposable RigQA place was opened. Screenshots are Studio window captures. The black timing strip belongs to a temporary LocalScript in the QA copy. It samples up to 600 RenderStepped intervals per phase, reporting frames divided by elapsed seconds and nearest-rank p95. It walks with Humanoid.MoveTo, then holds real prompts. It never sets inventory or wave state.

## Results

1. **Partial | Cold join.** [Loading](qa/join.jpg) at 8.2 s after F5, [register](qa/spawn.jpg) by 15.1 s in the baseline. This brackets the transition but cannot prove control under 15 s. In the [scripted route](qa/siege.jpg), client time was 2.8 s at character availability, 18.9 at charter acceptance, 24.7 after salvage, 30.0 after the fence and 35.5 with wave 1 live. Relative intervals were 21.9, 5.3 and 5.5 s from character to salvage, salvage to fence and fence to wave. Prompt timestamps include a short acknowledgement delay. The client clock excludes Studio startup. These are reproducible interactions, not human discovery times.
2. **Pass | Normal spawn.** [Third-person camera](qa/yard.jpg) behind the avatar facing the turntable, with free cursor input. The west crates are off axis. [Mechanic collected three scrap](qa/route.jpg) and [built one fence](qa/fence.jpg). Failed loads and retry cancellation passed in crew-spawn headlessly.
3. **Partial | Owner flight.** V changed [grounded to flying](qa/flight.jpg), brackets stepped [60 to 70](qa/speed.jpg) and [back](qa/slower.jpg). [Landing](qa/land.jpg) returned to standing at the yard. N changed [16.40 to noon](qa/noon.jpg) and [restored 16.40](qa/prior-clock.jpg). The old hint overflowed its panel. [Recheck](qa/signed.jpg) shows the shorter hint inside it.
4. **Pass | Desktop opening panels.** The [register](qa/register.jpg) used to uncover [a second sign-on instruction](qa/chartered.jpg). After removing automatic guide opening, [confirmation](qa/signed.jpg) advances directly to salvage. [J guide](qa/guide.jpg), [T desk and ledger](qa/desk.jpg) and [M map](qa/county.jpg) displayed legibly. H initially did nothing. [H now opens the same map](qa/map-h.jpg).
5. **Partial | NPCs.** [Yard](qa/yard.jpg), [crate](qa/route.jpg) and [workshop](qa/fence.jpg) show upright figures. The armored figures have mottled surfaces. No profile adjustment without closer views.
6. **Pass with concerns | Wave 1.** [Three lane timers](qa/siege.jpg) switched to [red](qa/outcome.jpg), then [breach and hull damage](qa/breach.jpg). The avatar remained at the Pump without firing, repairing or using Q. [The watch held](qa/resolved.jpg) at 60% hull with one fence, zero earned scrap and an injured resident. [Clear at 93.8 s](qa/clear.jpg) was 58.3 s after start. This route survived unaided. The camera missed most attackers. The First Watch strip already suggested spending before wave 1 and overlapped the last breach on clear.
7. **Measured | Desktop.** [Spawn 53.1 FPS, 29.6 ms p95. Wave 56.6 FPS, 24.2 ms p95](qa/clear.jpg). Local Studio with instrumentation, one run.

Headless rerun passed admin-flight, crew-spawn, pipboy-theme, rthro-fit, next-step-warning, charter-roles, wave-pacing-50, worker-mesh, workshop-mesh and opening-controls. The five known terrain failures were outside this run.

## Not verified

- Two-client timing, live non-owner denials and server log. Simulated owner validation only.
- Failed spawn in Studio, sustained climb and descent, and high-altitude landing. A brief Space press did not prove ascent.
- Portrait phone and controller layouts, physical-device performance, GameOver visuals and real first-time player behavior.
- Three views of every NPC type and district, detailed material and joint checks, and full enemy stride.

## Implementation checks

1. [Early movement](qa/early.jpg) after a four-stud MoveTo request crossed the three-stud distance threshold before Ready at client time 0.9 s. [Register loaded](qa/early-ready.jpg). Crew-spawn and voxel-stream passed.
2. [Register](qa/skip.jpg) and [Soldiers preview](qa/soldiers.jpg) showed the Q abilities and charter effects. [Skip](qa/skipped.jpg) from Soldiers gave the default two scrap. Corrected the malformed separators seen in these captures. Charter-roles passed.
3. [Corrected register and horizontal movement before Ready](qa/charter-final.jpg). Beam moved from [crate](qa/beam-crate.jpg) to [workshop](qa/beam-workshop.jpg) to [Pump](qa/beam-pump.jpg) and [hid in combat](qa/beam-off.jpg). Opening-controls and wave-pacing-50 passed.
4. Studio iPhone 17 Pro landscape emulator showed the full warning [after one fence](qa/phone-fence.jpg) and [at the Pump](qa/phone-pump.jpg). It [cleared during the siege](qa/phone-wave.jpg). Opening-controls and next-step-warning passed. The emulator was switched on after spawn, so this run measured desktop spawn and emulated wave frames.
5. [First Watch held](qa/phone-payoff.jpg) showed the actual zero net gain, Wave 2 unlock and desk goal. [Emulator run from join](qa/phone-metrics.jpg) measured spawn at 55.2 FPS and 25.0 ms p95, then wave 1 at 60.0 FPS and 22.8 ms p95. [The warning](qa/phone-route.jpg) remained readable. Wave-pacing-50 covered zero and positive gains, both goals and suppression after a loss or later wave.

## Follow-up checks

- **Pass after fixes**. The [client console](qa/console-qa.jpg) exposed a nil workshop tip and an indefinite wait for an optional service. The tip is now in scope before draw runs. The counter client exits when no counter is installed. [Workshop](qa/final-workshop.jpg) rendered and the [client console](qa/final-console.jpg) showed zero errors. One unavailable content ID remains. The [server](qa/server-log.jpg) also reported missing WorkshopPayload. CounterStock and the supplied workshop package are absent from this checkout. The separate camp lot and service counter remain unverified.
- **Pass with layout concerns**. [Register](qa/final-register.jpg), [map](qa/final-map.jpg), [ledger](qa/final-ledger.jpg) and [guide](qa/final-guide.jpg) in iPhone 17 Pro landscape. Owner controls and checklist now draw behind the menus. The Roblox tool bar still competes with the lower row of register and guide buttons. Map labels are small.
- **Pass**. In the disposable place a server probe killed the character [during flight](qa/airborne.jpg). The HUD changed to [grounded at death](qa/death.jpg) and remained [grounded after respawn](qa/respawn.jpg).
