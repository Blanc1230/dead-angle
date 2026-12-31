# DEAD ANGLE: architecture and working rules

Photorealistic, slow, tense indoor FPS for one player against AI. Godot 4.8 (GDScript, Forward+, native Metal), Apple M5, 24 GB.
Tagline: *You never see the entire room.* / 你永遠無法看見房間的全貌。 Think architectural photography and psychological-thriller cinema.

## Layout
| Path | Holds |
|---|---|
| `game/` | Godot project (`res://`). Everything that ships |
| `game/core` | shared types: Layers, Surface, Spring3, PlayerCommand, DamageInfo, Hitbox, Interactable, WeaponData, DifficultyData, MapInfo, MissionConfig |
| `game/autoload` | Events, Settings, Profile, Game, Fx, AudioDirector, Perf; `game/qa/qa.gd` is the QA autoload |
| `game/player` `weapons` `ai` `mission` `interact` `fx` `ui` `audio` `maps` | one system each |
| `game/data` | `.tres` data: maps, difficulties, weapons |
| `source/` | Blender/Python authoring scripts. Every generated asset must be reproducible from here |
| `downloads/` | raw third-party files, git-ignored |
| `docs/assets/*.json` | asset manifest fragments (one per area), merged into `docs/ASSETS.md` |
| `docs/api/` | class reference of the exact engine build. grep it instead of guessing an API |

## Tools (always use these, never call the engine or Blender directly)
- `tools/gd import | check | headless | run | perf | editor | export` (see `tools/gd` for help). They hold locks so parallel workers do not corrupt the import cache or overload the Mac.
- `tools/bl script.py args` headless Blender 5.1. `tools/venv/bin/python` has numpy, scipy, pillow, soundfile, imageio-ffmpeg.
- `tools/gd check -- -- --only=player,weapons` compiles only those folders.
- Default time limit for a run is 90 s. Keep test scripts under a minute; split long ones and run the parts in parallel.
- Never leave a game window or process running. Never `pkill` by name: other workers share the machine.

## Rules
1. Own only the files your task lists. Need something elsewhere? Use the published API; if it is missing, report it rather than editing another owner's file.
2. Systems communicate through `Events` signals and the APIs below. No system searches the tree of another one.
3. Static typing everywhere. Tabs. Compact code. Comments only for why. No file above about 500 lines: split by responsibility.
4. All sizes in metres, real-world scale. Player capsule radius 0.30, standing 1.80 (eye 1.66), crouched 1.25 (eye 1.10). Doors 0.95 x 2.10 clear, corridors at least 1.4 wide, steps 0.17 x 0.28, ceilings 2.6 to 3.2 unless designed otherwise.
5. Models face -Z in Godot, +Y up. Weapon models point along -Z, origin at the grip.
6. Only assets that are CC0, CC-BY, MIT, OFL or made here. Register every third-party file in `docs/assets/<area>.json`: `{name, creator, source_url, license, attribution, modifications, project_path}`. Nothing ripped, nothing unclear. Brands, logos and real weapon names never appear.
7. Physics runs at 120 Hz with interpolation. Call `reset_physics_interpolation()` after teleporting. Mouse look is applied in `_process`/`_input`, never delayed to the physics tick.
8. Budget at 1920x1080 output on the High preset: 16.6 ms GPU, 6 ms CPU with 12 enemies. Shadowed lights visible at once: at most 8. Pool everything spawned in combat.
9. A thing is finished only when you have run it and looked at the picture. Report what failed or was not tested. Never invent a result.
10. Do not commit. The lead commits.

## Physics layers: see `core/layers.gd`
Sight rays use `Layers.SIGHT` (glass is transparent, curtains are not). Bullets use `Layers.BULLET`. Colliders carry `set_meta("surface", StringName)`; read it through `Surface.of(collider)`.

## Runtime flow
`main.tscn` = World (Node3D, one mission or the menu stage) + UI (CanvasLayer). `Game.start_mission(MissionConfig)` loads the map on a thread, instances map, player and MissionDirector, then BRIEFING; `Game.begin_play()` starts PLAYING. `MissionDirector` calls `Game.finish_mission(result)` once. `UI` only reacts to `Events.game_state_changed` and calls `Game.*`.
Result dictionary keys: `success, reason (complete|died|aborted), map, mode, difficulty, time, shots, hits, headshots, kills, enemies_total, damage_taken, health_left, ammo_left, objectives_done, objectives_total, waves, score, grade (S A B C D), new_best`.

## Published APIs
**Player** (`class_name Player extends CharacterBody3D`, `player/player.tscn`): `health: float`, `max_health`, `alive: bool`, `command: PlayerCommand`, `controller` (object with `poll(delta) -> PlayerCommand`; the QA bot replaces it), `camera: Camera3D`, `eye_position() -> Vector3`, `aim_direction() -> Vector3`, `stance: StringName (stand|crouch)`, `lean: float`, `speed() -> float`, `is_light_on() -> bool`, `exposure() -> float` (0..1 how visible the player is: room light, stance, own flashlight), `take_damage(DamageInfo)`, `teleport(Transform3D)`, `set_look(yaw, pitch)`, `add_view_kick(pitch_rad, yaw_rad)`, `weapons: WeaponRig`, `freeze(bool)`.
**WeaponRig** (`class_name WeaponRig extends Node3D`, child of the player camera): `equip(primary: WeaponData, secondary: WeaponData, utility: StringName, difficulty)`, `current: WeaponData`, `ammo_in_magazine`, `ammo_spare`, `is_reloading()`, `is_aiming() -> bool`, `aim_fraction: float`, `add_ammo(slot, rounds)`, `tick(cmd: PlayerCommand, delta)` called by the player.
**Enemy** (`class_name Enemy extends CharacterBody3D`, `ai/enemy.tscn`): `setup(spawn: EnemySpawn, difficulty: DifficultyData, rng: RandomNumberGenerator, personality: StringName = &"")`, `alive`, `state: StringName`, `take_damage(DamageInfo)`, `stun(seconds)`, `hear(position, loudness_m, kind, source)`, `receive_report(position, confidence, from)`, `last_known_player: Vector3`, `assault(position)` for survival waves, signal `died(enemy)`.
**Door** (`class_name Door extends Node3D`, `interact/door.gd`): `is_open()`, `openness: float 0..1`, `locked`, `request_open(by: Node, quiet := false)`, `request_close(by)`, `passage_centre() -> Vector3`, `leaf_width`, `leaf_height`.
**LightSwitch**, **BreakableGlass**, **PhysicsProp**, **Curtain**, **MissionItem**, **Pickup**: `interact/`. BreakableGlass has `size: Vector2`, `shatter(position, direction, by)`.
**MapRoot / RoomVolume / EnemySpawn**: `maps/*.gd`. AI reads `Game.map.light_level(pos)`, `cover_points`, `room_at`.
**Fx**, **AudioDirector**, **Settings**, **Profile**, **Perf**: `autoload/*.gd`; signatures there are fixed.
**Noise**: whoever makes a sound the AI may hear emits `Events.noise(position, loudness_m, kind, source)`. Loudness = distance in open air; the AI attenuates it along the walkable path and through closed doors.
**Settings**: read with `Settings.get_value(&"camera/fov")`, react to `Settings.changed(key, value)`. Every key in `DEFS` must have a real effect; the owner of the affected system implements it.
**Text**: every visible string is a translation key in `locale/strings.csv` (columns `keys,en,zh_TW`). Traditional Chinese as used in Taiwan. Add keys in your own fragment `locale/<area>.csv`; never hard-code text.

## Map contents contract
Scene root `MapRoot`. Children: `Geometry` (lightmapped meshes and StaticBody3D), `Props`, `Lights`, `Interactive` (doors, switches, glass), `Probes`, `Nav` (NavigationRegion3D), `Rooms` (RoomVolume), `Markers`.
Every map needs at least 4 player starts, 3 times the maximum enemy count in spawns split into coherent groups, 6 objective points, 2 extraction points, 8 wave spawns, cover points through every combat space, and named camera marks for previews and QA.

## QA arguments (after the second `--`)
`--qa=shot --map=<id> --mark=<name>|all --out=<dir>` pictures from camera marks. `--qa=smoke --map= --mode= --difficulty= --seed=` a bot plays a mission. `--qa=perf` measured flythrough and combat. `--qa=ui --screen=<name> --lang=` screen captures. `--qa=nav --map=` navigation audit. Results are printed as one line starting with `QA_RESULT ` followed by JSON.

## Art direction
Photographic, restrained. AgX tone mapping, natural colour temperature, every light has a believable source. Shadow detail stays readable. No exaggerated bloom, flare, saturation or teal-orange grading. Interface: charcoal `#0B0C0B`/`#141614`, warm off-white `#E8E3D8`, muted grey `#8C8D86`, military green `#5D6B4E`, amber `#C98A2B` used sparingly, dark red `#8E2F26` only for warnings. Square corners, thin rules, precise grid, no glow.

| | THE RESIDENCE 私邸 | WARD 17 第十七病區 | LEVEL 38 三十八樓 |
|---|---|---|---|
| Building | brutalist concrete villa | half-abandoned hospital | skyscraper financial offices |
| Time, weather | 23:40, heavy rain | 04:17, overcast | 17:35, sunset |
| Colour | warm yellow against deep blue | grey-green, cold white | amber, dark grey |
| Space | double height, glass, courtyard | long corridors, wards, curtains | glass partitions, open plan |
| Feeling | private, uneasy | oppressive, unknown | lonely, exposed |
| Opponents | 5 to 12 | 8 to 18 | 10 to 22 |

## Contract: weapon scenes (`assets/weapons/<id>/<id>.tscn`)
Root `Node3D` at the firing-hand grip, barrel along -Z, +Y up, real size. All moving parts are separate nodes with their origin at the pivot or rest position so code can animate them by transform alone.
- Meshes: `Body`; `Bolt` (or `Slide` on the pistol, `Pump` + `Bolt` on the shotgun), `ChargingHandle`, `Trigger`, `Selector`, `Magazine` (removable; the shotgun has `ShellLifter` and a loose `Shell` instead), `Sight` meshes (rails, housings, glass), `Stock`. Missing parts are allowed; code checks with `get_node_or_null`.
- `Marker3D`: `Muzzle` (-Z out of the bore), `Eject` (+X direction of the casing), `SightLine` (on the optical axis at the rear of the sight, -Z forward: aiming brings the eye onto this axis at `sight_eye_distance`), `GripR`, `GripL` (palm targets with orientation: -Z along the fingers' pointing direction, +Y out of the back of the hand), `MagWell` (seated magazine origin; -Y is the pull direction), `LightMount`.
- Root metadata: `bolt_travel` (metres, +Z rearward), `pump_travel`, `trigger_deg`, `mag_drop` (Vector3), `hand_pose_r`, `hand_pose_l` (names of finger poses in the arms rig).
- Two LODs inside the same scene are not needed for the view model; `assets/weapons/<id>/<id>_world.tscn` is a light version (at most 6k triangles) for enemies and pickups, same root, with `Muzzle` and `GripL`.
- View-model materials set `use_z_clip_scale` (0.35) and stay on render layer 1 so world lights, shadows and probes reach them.
**Arms** (`assets/weapons/arms/arms.tscn`): root `Node3D` `Arms` with `Skeleton3D` (both arms from shoulder to fingertips), script `weapons/arms_rig.gd` (owner: weapons). Bones: `upper_arm.R/.L`, `forearm.R/.L`, `hand.R/.L`, and `thumb|index|middle|ring|pinky` `.01..03` `.R/.L`. Finger poses are stored in `assets/weapons/arms/poses.json`: `{pose_name: {bone: [qx,qy,qz,qw]}}` with at least `rifle_grip, pistol_grip, handguard, c_clamp, pistol_support, pump, mag_hold, shell_hold, open, relaxed, flat`.

## Contract: enemy body (`ai/body/enemy_body.gd`, `class_name EnemyBody extends Node3D`, owner: characters)
Visual rig plus hitboxes, with no decisions in it. `Enemy` (owner: ai) drives it every frame:
- `build(look: int, personality: StringName, weapon_id: StringName, rng)` chooses one of the character variants and attaches the world weapon.
- `locomotion(local_velocity: Vector3, stance: StringName, turn_rate: float)` stance: `stand|crouch|sit|lean|guard`
- `aim_at(point: Vector3, weight: float)` spine, shoulders and weapon point there; `look_at_point(point: Vector3, weight: float)` head and eyes only.
- `action(name: StringName) -> float` one-shot upper or full-body action, returns its duration: `reload, open_door, flinch_front, flinch_back, flinch_left, flinch_right, flinch_leg, stunned, signal, check_corner, search_low, startled, surrender_idle`
- `fire()` recoil and muzzle effect; `muzzle_transform() -> Transform3D`; `head_position() -> Vector3`; `chest_position()`
- `die(info: DamageInfo)` animation blended into a ragdoll with sane limits; it settles, then freezes. `set_quality(distance: float)` lowers the update rate when far or unseen.
- signal `footstep(left: bool)` at real foot contacts, used for sound.
- Hitboxes (`core/hitbox.gd`): head x4.0, torso x1.0, vest x0.6, arm x0.55, leg x0.6, following the bones.

## Additions published after the first build round
**Player**: `add_view_kick(pitch, yaw, recovery := 0.0)`, `aim_screen_position() -> Vector2` (where the bore points; differs from the screen centre in the body camera profile), `ray_exclusions()`, `is_sprinting()`, `is_vaulting()`, `crouch_fraction`, `sprint_fraction`, `step_phase`, `look_rate`, `grounded`, `freeze(bool)`. `fx.lens_point(p)` maps an unprojected world point through the lens distortion. `player/camera_fx.tscn` with `bind(camera)` gives the image pass to any other camera. The player applies the difficulty damage factor only when `DamageInfo.source` is set.
**WeaponRig**: `chambered`, `spread_deg()`, `bore_ray()`, `light_transform()`, `is_busy()`, `fire_mode()`, `utility_id`, `utility_count`, `add_utility(n)`, `muzzle_blocked()`. The view model also uses render layer 2 for a weak fill light.
**EnemyBody**: `static obtain()`, `recycle()` (call it before the Enemy is freed, otherwise the pool stays empty), `static drain()`, `react(info: DamageInfo)`, `action(name, seconds := 0.0)`, `alertness` (-1 automatic, 0 calm to 1 ready), signal `came_to_rest`. 15 looks (`BodyLook.LOOKS.size()`); deal different ones inside a group. "sit" spawns need a seat 0.46 to 0.48 m high with its front edge 0.3 m ahead of the marker, "lean" spawns a wall 0.30 m behind it.
**Door**: `request_ajar(by, fraction, quiet)`, `unlock()`, `handle_position()`, `usable`; exports `style`, `swing` (away|front|back), `wall_thickness`, `hardware`. `leaf_width` x `leaf_height` is the wall opening. **BreakableGlass**: `pane_material`, `shatter(position, direction, by, force)`. **Curtain**: `toggle`, `draw_to`. **LightSwitch**: `set_on`. Rigid props may have `hit_by_bullet(position, direction, impulse)`.
**RainSystem** (`fx/rain.tscn`): `bake()`, `is_exposed(p)`, `window_material()`, `ground_material()`.
**AudioDirector**: `pass_by(from, to, supersonic)`, `ballast(pos, lit, strength)` at each change of a flickering tube, `strike(dir, distance)` for lightning, `play_music`, `stop_music`, `stop(handle, s)`; `SoundEmitter` nodes for machines, water, wind; `RoomVolume.set_meta("exposure", 0..1)` overrides the measured share of glazing. Details in `docs/AUDIO.md`. It already plays the death voice and the body fall on `Events.enemy_died`, and ends whatever was attached to that person with `play_on` or `play_attached`. `play_flat(id, db)` is a voice in the player's ear, `rustle(heavy)` the player's clothing, `sample(ids)` what the volume page plays, also during a pause.
**Skyline** (`materials/sky/`): camera far at least 5000 where it is visible, `apply_to(environment)`, `sun_direction()`, `heading`, `free_radius`.
**Materials on upper storeys**: `set_instance_shader_parameter(&"floor_y", <floor height>)`; optional `age` 0..3. Repeated ward props: `wear_seed` 0..10.
**World pipeline**: `docs/maps/PIPELINE.md`. **QA driver**: `tools/qa` (smoke, matrix, soak, flow, persist, nav, shot, perf, quick).
**Leave the game tree alone while importing**: put new `class_name` scripts in place only together with a `tools/gd import`, otherwise every running tool of the others fails.
