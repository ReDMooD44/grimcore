# Vuruş Hissi ve Ses Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Hitstop, camera shake, damage numbers, particles and a central AudioManager, all driven by existing signals.

**Architecture:** `FeelEvents` autoload is the channel; `GameFeel` autoload scene hooks raw signals via `node_added` and hosts one child node per effect; `AudioManager` autoload plays pooled SFX with file-or-placeholder streams.

**Tech Stack:** Godot 4.7.2 GDScript, GL Compatibility, headless test suites.

**Spec:** `docs/superpowers/specs/2026-11-19-vurus-hissi-design.md`

## Global Constraints

- Do not change combat, save or UI logic. Only allowed edit in combat code: remove `start_hit_stop(packet.hit_stop)` from `Player._on_hit_landed`.
- Hitstop durations: 0.04 normal, 0.06 heavy (`attack.hit_stop >= 0.06`), 0.07 crit; `Engine.time_scale = 0.05` while frozen.
- Pitch random in [0.9, 1.1]; SFX bus `SFX`.
- Tests: new suite `tests/feel_test.tscn`, added to `test.ps1`; `isolate_save()` first.
- Built-in font: only digits and plain letters in damage numbers.

## Review Focus

1. Time scale left below 1 after a scene change or pause — must return to 1.
2. Effect handlers running before the owner's own handler (`dealt` still 0) — hook deferred.
3. Freed hurtbox / enemy at handler time — guard with `is_instance_valid`.
4. Same sound fired many times in one frame (multi-hit) — 30 ms throttle.
5. Other suites' frame-count tests slowed by global hitstop — whole suite must stay green.

---

### Task 1: Channel, director, hitstop

**Files:** Create `scripts/feel/feel_events.gd`, `scripts/feel/game_feel.gd`, `scripts/feel/hit_stop.gd`, `scenes/feel/game_feel.tscn`, `tests/feel_test.gd/.tscn`. Modify `project.godot` (autoloads), `scripts/player/player.gd` (one line), `test.ps1`.

**Interfaces — Produces:** `FeelEvents` signals per spec; `HitStop.duration_for(packet: DamagePacket) -> float` (static), `HitStop.is_active() -> bool`.

- [ ] Write tests: hurtbox hit on enemy emits `enemy_hit` with dealt and crit; player hurt emits `player_hurt`; enemy death emits `enemy_died`; player state changes emit swing/dash/jumped/landed; `duration_for` gives 0.04/0.06/0.07; a player hit sets `Engine.time_scale` < 1 and it returns to 1; player's `_hit_stop` stays 0.
- [ ] Run `.\test.ps1 -Only feel_test` — Expected: FAIL (missing classes).
- [ ] Implement; run — Expected: PASS. Commit.

### Task 2: Camera shake and damage numbers

**Files:** Create `scripts/feel/camera_shake.gd`, `scripts/feel/damage_numbers.gd`, `scripts/feel/damage_number.gd`, `scenes/feel/damage_number.tscn`.

**Interfaces — Produces:** `CameraShake.add(strength: float, time: float)`, `CameraShake.LIGHT/CRIT/HURT`; `DamageNumber` node with `text`, `crit`.

- [ ] Tests: after enemy_hit the camera offset moves and returns to zero; hurt strength > crit > light; damage number spawned with the dealt value, crit bigger and gold, freed after its life.
- [ ] Run — FAIL; implement; run — PASS. Commit.

### Task 3: Particles

**Files:** Create `scripts/feel/particle_fx.gd`, `scenes/feel/hit_spark.tscn`, `dust.tscn`, `death_burst.tscn`.

- [ ] Tests: enemy_hit spawns a hit spark, dash and landed spawn dust, enemy_died spawns a death burst; each is a one-shot GPUParticles2D and is freed after its lifetime.
- [ ] Run — FAIL; implement; run — PASS. Commit.

### Task 4: AudioManager and sound cues

**Files:** Create `scripts/audio/audio_manager.gd`, `scripts/audio/placeholder_sounds.gd`, `scripts/feel/sound_cues.gd`; modify `project.godot`, README, `docs/mimari.md`.

**Interfaces — Produces:** `AudioManager.play(name: StringName) -> AudioStreamPlayer`, `AudioManager.stream_for(name) -> AudioStream`, `AudioManager.SOUNDS`.

- [ ] Tests: every name in `SOUNDS` has a stream (placeholder when no file); played on bus `SFX`; 40 plays give pitches all within [0.9,1.1] and not all equal; same sound twice within 30 ms plays once; plays while the tree is paused; Button press plays `click`; enemy_hit plays `hit`, crit plays `crit`.
- [ ] Run — FAIL; implement; run — PASS. Full suite green; APK and web export. Commit.
