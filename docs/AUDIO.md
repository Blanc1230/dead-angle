# Audio

Nobody has listened to this mix yet. Everything below was judged by measurement (loudness, spectra, onsets, seams) and by looking at spectrograms. Rendered moments for a first listening pass are in `downloads/audio/mixes` (not in the repository).

## Parts
| File | Job |
|---|---|
| `game/autoload/audio_director.gd` | The only entry point for other systems. Shots, footsteps, voices of opponents, heartbeat, music, strikes |
| `game/audio/bank.gd` | id -> files, bus, wanted loudness, distance model, polyphony, priority. Aliases and fallbacks |
| `game/audio/bank_levels.gd` | Generated: number of takes and measured loudness of every sound |
| `game/audio/voices.gd` | 28 positional and 12 flat voices, stealing, smoothing, filters |
| `game/audio/acoustics.gd` | Straight line, around an edge, along the walkable way, through walls and doors |
| `game/audio/reverb_sends.gd` | Which reverb a voice excites |
| `game/audio/mixer.gd` | Buses, user volumes, dynamic range, ducking, headphones, hearing loss, pause |
| `game/audio/ambience.gd`, `ambience_data.gd` | Beds, windows and doors to the outside, rare noises, emitters |
| `game/audio/sound_emitter.gd` | Node for map builders: a place that hums, drips or rattles |
| `source/audio/*.py` | Reproduces every file in `game/assets/audio` |

## Using it
- `play(id, position, volume_db)`, `play_on(id, node)`, `play_first_person(id)`, `play_ui(id)`, `shot(weapon, muzzle, first_person)`, `footstep(surface, position, speed, first_person)`, `enter_map(map)`, `set_listener_room(room)`, `deafen(seconds)`, `stop_world()` are the published calls. Pass 0 dB: the bank already holds the right level.
- Additions: `play_at` and `play_attached` return a handle for `stop(handle, seconds)` and `set_volume(handle, db)`; `pass_by(from, to, supersonic)` for bullets that miss the listener (it ignores paths further away than 4.5 m); `ballast(position, lit, strength)` at every change of a flickering tube; `strike(direction, distance_m)` emits the signal `lightning(strength, direction)` at once and plays the thunder after the real delay; `thunder(direction, db)`; `play_music(id, fade)`, `stop_music()`; `stats()`.
- `play_flat(id, db)` has no place and uses the bus of the sound itself: the voice on the player's radio. `rustle(heavy)` is the player's clothing (crouching, rising, leaning, moving the sights). `sample(ids)` serves the volume page.
- What is attached to an opponent (his words, his breath, reloading, the pump) fades within 0.05 s when he dies, so start such sounds with `play_on` or `play_attached`. The player has one mouth: a cry ends the breath, the last cry everything. All pellets of a shell are one blow and one cry.
- Opponents never hear this system. What they may notice is reported with `Events.noise`.
- `play_from(id, direction, db)` is for a call of which only the direction counts, such as the voice before an assault: no wall takes anything from it. `lamp_hum(lamp, on)` ends and begins the hum of the ballast at a lamp; wall switches and failing tubes call it. Switch cabinets hum with the same sound and are left alone.
- Steps on the shards of a broken pane sound like glass, and carry as far, until the shards disappear (`BreakableGlass.underfoot(feet)`). Rounds that meet concrete, stone, metal or tile at a flat angle whine off: `Fx.impact(..., flight)`, limits as `glance` in `fx/fx_surfaces.gd`.
- Names without a floor (`casing_rifle`, `mag_drop`, `device_bounce`, `body_fall`) look up the surface under them. Handling names (`mag_in`, `bolt_release`, ...) pick the version of the weapon in the player's hands.
- Doors: `door_<wood|metal|hospital|swing|glass>_<handle|open|close|slam|creak|locked>`. Impacts: `impact_<surface>` for all of `Surface.TYPES`. Knocks: `knock_<wood|metal|glass|plastic|ceramic|soft|paper>` and aliases for the other surfaces.
- `SoundEmitter`: set `sound` to a `loop_*` id, or to any other id for a sound that repeats at random intervals. At most six loops sound at once, the loudest at the listener win.
- `RoomVolume.reverb`: `room_small room_soft room_medium room_large corridor tile stairwell garage outdoor` (aliases such as `tile_small`, `stair`, `hall_hard`, `room_dead`, `exterior` work). `RoomVolume.ambience` may name a tone (`tone_home tone_soft tone_plant tone_ward tone_corridor tone_office tone_server tone_empty`); without it the table of the map in `ambience_data.gd` decides, by room id first and then by reverb. The share of glazing around a room is measured when the map is entered: only panes with open air behind them count, no partitions and no mirrors, and the map needs no exterior room for it. `set_meta("exposure", 0..1)` on a RoomVolume overrides it.

## Adding or changing a sound
1. Put it into one of `source/audio/build_*.py` (`build_all.py` runs them all, in about 2 minutes) with `st.put("folder/name", [takes], [source ids])`. All takes get the same loudness and leave headroom; anything longer than 3 s becomes OGG, slow dark loops are stored as WAV with `rate=` because Vorbis leaves a small step at the seam.
2. Run the build module, then `source/audio/finish.py` (level table), `source/audio/credits.py` (manifest) and `tools/gd import`.
3. Add one line to `SOUNDS` in `bank.gd`: file, kind, wanted loudness. Kinds hold bus, reach, polyphony, priority, pitch spread and reverb send.
4. `tools/gd tool res://qa/tools/audio_validate.gd --out=<dir>` and `source/audio/analyse.py <dir> bank`.
Raw recordings are fetched with `source/audio/fetch.py guns|fsd|commons` (Zenodo asks for 10 s between requests, so the foley takes about an hour).

## Levels
`level` is the loudest 100 ms in LUFS at the ear while the source is closer than `reach`; beds and music use integrated loudness. The engine gain is level minus measured file loudness. Reference points at full range: own rifle -9.5, opponent's rifle in the same room -11, suppressed SMG -19, door slam -14, reload -22 to -31, own walking steps -34, opponents' walking steps -28.5 at 2.4 m, the player's radio -28, a steel target against its stop -12 and its catch -19 at 3 m, rain outside -31, room tones -47 to -57, the player's clothing -48. That is as low as an opponent who walks on carpet 10 m away or creeps on it 5 m away, compared in the octaves where the step is strongest, so cloth never covers a step.

## How sound travels
Positional sounds fall by 6 dB per doubling of distance beyond `reach`. Losses: wall -27 dB and dull, a second wall -13, wooden door -14, steel door -19, pane or glass door -9, curtain -1.5, each corner on the way -3. When the straight line is blocked, the walkable path is searched; if that way is louder, the sound is placed in the direction of the first opening at the distance really travelled. Each voice is updated about 8 times a second, results are shared between sounds from the same spot.
`AudioStreamPlayer3D` can only feed a reverb bus through an `Area3D`, and then also takes its dry bus from the area. `ReverbSends` therefore owns 22 areas that cover the whole world, one per physics bit 10 to 31, and a voice selects its pair of buses by `area_mask`. **Those bits are reserved for audio.**
Noises of the building from other rooms (place `room` in `ambience_data.gd`: pipes, lifts, distant doors) are recorded as what is left of them behind walls, so walls do not take their share again. They come from the direction of a room 4 to 26 m away and ring there, lose 0 to 6 dB and some highs with the distance, and reach the ear at -38 to -52 LUFS.
Shots do not use the reverb buses: they have recorded-report tails convolved with modelled rooms (small, medium, large, corridor, outdoor).

## Engine facts measured on this build
- An area with a reverb bus replaces the dry bus of the player unless `audio_bus_override` is set as well.
- `attenuation_filter_db` acts as a high shelf of twice its value times (1 - gain).
- `AudioEffectCompressor` multiplies the overshoot by 2.08 before applying the ratio; a set ratio of 4 inverts loud and quiet. `AudioMixer.engine_ratio` corrects this.
- `panning_strength` saturates at 1.0 with a project strength of 0.8: 13 dB between the ears at 90 degrees.
- `AudioEffectReverb` cannot decay faster than about 0.5 s. Measured decay: small and soft 0.5 s, medium 0.6, tile 0.6, corridor 0.9, large 1.3, garage 1.8, stairwell 2.3, outdoor 0.7. Small and soft rooms differ from medium ones by level and damping.
- A WAV loop whose `loop_end` equals the number of samples reads past the end and clicks, and QOA is noisy in its first samples. WAV loops therefore carry one QOA frame (5120 samples) of lead-in and 8 samples of guard, and `SoundBank.set_loop` places the loop between them.
- Vorbis loops of dark material step at the seam, so those are WAV at 8 to 24 kHz.
- Streams loaded with `ResourceLoader.load` on a worker thread leave leaked objects at exit; the bank is loaded in slices on the main thread instead.
- `AudioStreamPlayer3D` fades in over its first mix block, about 11 ms: a file that begins with its peak loses 2 to 6 dB of that peak, which a flat player keeps. The rest is 3 dB quieter in each ear than on a flat player.

## Options
| Setting | Effect |
|---|---|
| `audio/master` and the six volumes | squared taper, 0 mutes the bus |
| `audio/dynamic_range` | full: limiter only; medium: 1.8:1 above -27 dB, +7 dB; night: 4:1 above -40 dB, +17 dB, ceiling -7 dB |
| `audio/headphones` | cross-feed 0.8 on the world bus, sounds behind the listener lose highs and 1.5 dB. The engine has no HRTF and this is not one |
| `access/reduced_flash` | halves hearing loss and lowers the tone in the ear by 10 dB |

A pause lowers the world by 9 dB and dulls it, except while the audio page is open: there everything sounds as in play. Every volume has a sample on its own bus, as loud as in play and without any effect on the hearing: at the first change, at most twice a second while a slider moves, and once for the last value. Rain and machines are heard anyway, the music too in the menu; during a pause its slider plays four seconds of it.

## Tests
`qa/tools/audio_validate.gd` (bank), `audio_acoustics.gd` (geometry), `audio_settings.gd` (every option, ducking, hearing loss), `audio_stress.gd` (voices, nodes, objects, cost), `audio_people.gd [--only=missions|death|steel|pump|cloth|radio|page]` (real missions: who is heard breathing, what ends with a person, steel, cloth, radio, samples during a pause), `audio_mixes.gd --part=guns|steps|amb_residence|amb_ward17|amb_level38 --out=<dir>` (renders), `audio_map.gd --map=<id>` (a finished map; `--survey` instead looks at every room: beds, one hour of building noises with their level at the ear, loops that cut each other off), `audio_world.gd [--only=tubes|hum|phone|glass|chair|glance|calls]` (failing tubes, lamps, telephone, shards underfoot, chairs, ricochets, the call before an assault), `audio_probe.gd` (engine facts), `audio_layout.gd` (writes the bus layout). `source/audio/analyse.py <dir> mixes [sheet.png]` prints the numbers and writes WAV files.

## Rendered mixes
<!-- mixes -->
Through the real mixer, defaults, medium dynamic range, 44.1 kHz.

| Moment | Integrated LUFS | Loudest 100 ms | Peak dBFS | Left-right dB | Spectral centre Hz |
|---|---|---|---|---|---|
| foe_halden6_closed_door | -35.4 | -32.3 | -23.8 | +0.0 | 441 |
| foe_halden6_far_rooms | -27.2 | -23.8 | -8.9 | +13.8 | 464 |
| foe_halden6_open_door | -18.9 | -14.7 | -3.3 | +0.2 | 653 |
| foe_halden6_same_room_6m | -20.2 | -15.4 | -2.4 | -6.8 | 633 |
| own_halden6_x5_corridor | -17.8 | -13.2 | -0.9 | +0.3 | 603 |
| own_halden6_x5_outdoor | -20.1 | -13.5 | -0.7 | +0.0 | 633 |
| own_halden6_x5_room_large | -18.6 | -12.8 | -1.0 | +0.1 | 599 |
| own_halden6_x5_room_medium | -16.8 | -12.0 | -1.0 | +0.1 | 551 |
| own_halden6_x5_room_small | -18.3 | -13.9 | -1.0 | +0.2 | 564 |
| own_kitec_x1 | -22.0 | -13.4 | -1.6 | +1.0 | 1181 |
| own_lode9_x1 | -25.0 | -16.6 | -1.0 | +0.6 | 779 |
| own_orsk12_x1 | -25.0 | -15.1 | -1.0 | -0.3 | 551 |
| own_tern9_x1 | -27.1 | -18.5 | -6.3 | +0.6 | 1535 |
| door_wood_normal | -28.3 | -22.3 | -7.2 | -5.0 | 2324 |
| enemy_alert_4m | -29.4 | -24.4 | -15.7 | -7.6 | 645 |
| foe_steps_5m_carpet | -43.3 | -38.9 | -25.2 | -6.1 | 1458 |
| foe_steps_5m_concrete | -40.0 | -32.7 | -15.1 | -6.4 | 511 |
| foe_steps_5m_wood | -39.6 | -35.1 | -20.1 | -6.3 | 499 |
| glass_shatter | -21.0 | -16.8 | -4.5 | -6.5 | 4440 |
| own_reload_halden6 | -27.5 | -20.3 | -4.3 | -0.0 | 3931 |
| own_steps_carpet | -41.8 | -36.5 | -26.7 | +0.0 | 964 |
| own_steps_concrete | -39.5 | -34.6 | -21.6 | +0.0 | 548 |
| own_steps_glass | -34.8 | -30.7 | -20.4 | +0.0 | 3538 |
| own_steps_metal | -36.0 | -30.7 | -17.3 | +0.0 | 519 |
| own_steps_soil | -40.6 | -34.2 | -21.6 | +0.0 | 186 |
| own_steps_tile | -38.4 | -33.6 | -18.6 | +0.0 | 519 |
| own_steps_vinyl | -40.6 | -35.1 | -21.8 | +0.0 | 751 |
| own_steps_wet | -38.1 | -34.0 | -21.2 | +0.0 | 876 |
| own_steps_wood | -38.4 | -33.1 | -20.3 | +0.0 | 472 |
| amb_level38_broken_window | -32.1 | -30.6 | -19.8 | -1.9 | 383 |
| amb_level38_glazed_room | -41.2 | -39.8 | -27.4 | +0.1 | 200 |
| amb_level38_inner_room | -49.6 | -48.3 | -36.5 | +0.0 | 75 |
| amb_level38_outside | -29.8 | -28.5 | -18.0 | +0.0 | 304 |
| amb_residence_broken_window | -30.7 | -29.2 | -19.7 | -1.8 | 1684 |
| amb_residence_glazed_room | -40.7 | -37.1 | -18.5 | +0.3 | 383 |
| amb_residence_inner_room | -47.6 | -45.6 | -31.6 | +0.0 | 50 |
| amb_residence_outside | -28.5 | -27.3 | -15.4 | -0.0 | 2000 |
| amb_residence_thunder | -30.3 | -29.4 | -18.5 | -1.7 | 1587 |
| amb_ward17_broken_window | -36.0 | -35.1 | -23.6 | -4.6 | 404 |
| amb_ward17_glazed_room | -45.0 | -43.7 | -32.6 | -0.1 | 197 |
| amb_ward17_inner_room | -45.0 | -43.9 | -32.8 | +0.1 | 264 |
| amb_ward17_outside | -35.5 | -33.3 | -23.4 | +0.1 | 376 |
| map_residence_court | -28.7 | -27.6 | -18.1 | +0.1 | 1968 |
| map_residence_garage | -37.4 | -33.6 | -23.6 | -0.3 | 462 |
| map_residence_hall | -42.9 | -41.0 | -28.1 | +0.0 | 491 |
| map_residence_living | -37.3 | -34.2 | -21.0 | -0.4 | 761 |
| map_residence_snug | -41.8 | -39.2 | -19.7 | -1.7 | 667 |

## Loudness table
File loudness is the loudest 100 ms (integrated for loops and music), gain is what the engine applies.
<!-- table -->
| Sound | Takes | Seconds | Loudness | Peak | Level | Gain | Bands dB (<200, <1k, <5k, >5k) |
|---|---|---|---|---|---|---|---|
| ambience/ballast_tick | 9 | 0.11 | -16.8 | -1.5 | -36.0 | -19.2 | -20 -15 0 -15 |
| ambience/city_closed | 1 | 42.00 | -17.1 | -3.0 | -47.0 | -29.9 | -2 -5 -30 -74 |
| ambience/city_deep | 1 | 42.00 | -19.1 | -3.0 | -55.0 | -35.9 | 0 -14 -46 -90 |
| ambience/city_open | 1 | 42.00 | -16.2 | -3.0 | -34.0 | -17.8 | -3 -4 -14 -54 |
| ambience/drip | 6 | 1.40 | -9.1 | -2.0 | -39.0 | -29.9 | -33 0 -24 -43 |
| ambience/far_door | 5 | 3.17 | -8.6 | -2.0 | -36.0 | -27.4 | -2 -6 -25 -64 |
| ambience/fridge_click | 4 | 0.32 | -14.9 | -2.0 | -40.0 | -25.1 | -1 -8 -13 -68 |
| ambience/glass_resonance | 5 | 2.87 | -9.5 | -2.0 | -42.0 | -32.5 | -1 -9 -29 -44 |
| ambience/glass_tick | 6 | 0.25 | -16.3 | -2.0 | -41.0 | -24.7 | -8 -7 -3 -17 |
| ambience/gust | 6 | 5.08 | -9.5 | -2.0 | -38.0 | -28.5 | -3 -5 -17 -43 |
| ambience/lift_motor | 3 | 11.81 | -8.2 | -2.0 | -40.0 | -31.8 | -1 -8 -32 -72 |
| ambience/loop_ballast | 1 | 12.00 | -9.4 | -3.0 | -46.0 | -36.6 | -4 -3 -14 -18 |
| ambience/loop_city_opening | 1 | 17.50 | -13.7 | -3.0 | -36.0 | -22.3 | -5 -2 -13 -52 |
| ambience/loop_computer | 1 | 12.00 | -13.4 | -3.0 | -46.0 | -32.6 | -4 -4 -7 -21 |
| ambience/loop_drip | 1 | 16.00 | -21.1 | -3.0 | -40.0 | -18.9 | -32 0 -18 -30 |
| ambience/loop_fire | 1 | 14.00 | -25.2 | -3.0 | -40.0 | -14.8 | -3 -5 -10 -11 |
| ambience/loop_foliage | 1 | 19.50 | -23.9 | -3.0 | -40.0 | -16.1 | -42 -9 -1 -14 |
| ambience/loop_fridge | 1 | 12.00 | -14.5 | -3.0 | -42.0 | -27.5 | -3 -3 -24 -39 |
| ambience/loop_glass_rain | 1 | 19.50 | -26.7 | -3.0 | -41.0 | -14.3 | -47 -6 -2 -14 |
| ambience/loop_gutter | 1 | 19.50 | -20.5 | -3.0 | -38.0 | -17.5 | -8 -6 -3 -13 |
| ambience/loop_lift | 1 | 13.00 | -13.0 | -3.0 | -40.0 | -27.0 | -1 -8 -26 -63 |
| ambience/loop_plastic | 1 | 16.00 | -23.5 | -3.0 | -45.0 | -21.5 | -6 -3 -7 -18 |
| ambience/loop_printer | 1 | 12.00 | -12.2 | -3.0 | -45.0 | -32.8 | -5 -5 -5 -13 |
| ambience/loop_pump | 1 | 13.00 | -16.7 | -3.0 | -40.0 | -23.3 | 0 -11 -22 -37 |
| ambience/loop_rain_opening | 1 | 16.50 | -13.5 | -3.0 | -34.0 | -20.5 | -24 -4 -3 -9 |
| ambience/loop_server | 1 | 13.00 | -12.6 | -3.0 | -34.0 | -21.4 | -13 -2 -6 -10 |
| ambience/loop_tap | 1 | 12.00 | -17.0 | -3.0 | -34.0 | -17.0 | -24 -13 -2 -5 |
| ambience/loop_vent | 1 | 12.00 | -14.2 | -3.0 | -42.0 | -27.8 | -8 -1 -12 -37 |
| ambience/overcast_closed | 1 | 42.00 | -15.0 | -3.0 | -53.0 | -38.0 | -2 -4 -38 -90 |
| ambience/overcast_open | 1 | 42.00 | -15.7 | -3.0 | -39.0 | -23.3 | -5 -2 -19 -71 |
| ambience/pipe_knock | 7 | 5.22 | -9.3 | -2.0 | -36.0 | -26.7 | -1 -10 -24 -61 |
| ambience/plastic | 6 | 3.16 | -10.8 | -2.0 | -40.0 | -29.2 | -8 -2 -6 -33 |
| ambience/printer_wake | 3 | 1.77 | -8.9 | -2.0 | -38.0 | -29.1 | -1 -7 -12 -22 |
| ambience/rain_closed | 1 | 40.00 | -26.2 | -3.0 | -43.0 | -16.8 | -8 -3 -5 -17 |
| ambience/rain_deep | 1 | 40.00 | -20.9 | -3.0 | -53.0 | -32.1 | 0 -13 -46 -88 |
| ambience/rain_open | 1 | 40.00 | -16.7 | -3.0 | -31.0 | -14.3 | -12 -4 -4 -10 |
| ambience/steel_creak | 6 | 4.55 | -10.9 | -2.0 | -40.0 | -29.1 | -4 -2 -23 -65 |
| ambience/thunder_far | 6 | 16.35 | -10.2 | -2.0 | -29.0 | -18.8 | 0 -18 -53 -85 |
| ambience/thunder_near | 4 | 9.58 | -11.1 | -1.5 | -20.0 | -8.9 | -1 -8 -29 -71 |
| ambience/timber | 7 | 0.69 | -17.5 | -2.0 | -38.0 | -20.5 | -8 -1 -10 -22 |
| ambience/tone_corridor | 1 | 31.00 | -14.9 | -3.0 | -49.0 | -34.1 | -3 -3 -13 -27 |
| ambience/tone_empty | 1 | 31.00 | -19.4 | -3.0 | -57.0 | -37.6 | 0 -15 -35 -57 |
| ambience/tone_home | 1 | 31.00 | -15.7 | -3.0 | -52.0 | -36.3 | -2 -5 -18 -36 |
| ambience/tone_office | 1 | 31.00 | -15.4 | -3.0 | -47.0 | -31.6 | -5 -2 -14 -41 |
| ambience/tone_plant | 1 | 31.00 | -15.5 | -3.0 | -47.0 | -31.5 | -3 -3 -16 -33 |
| ambience/tone_server | 1 | 31.00 | -13.7 | -3.0 | -36.0 | -22.3 | -6 -5 -5 -10 |
| ambience/tone_soft | 1 | 31.00 | -16.9 | -3.0 | -56.0 | -39.1 | 0 -11 -27 -48 |
| ambience/tone_ward | 1 | 31.00 | -15.3 | -3.0 | -50.0 | -34.7 | -3 -4 -15 -31 |
| ambience/vent_tick | 6 | 0.38 | -14.7 | -2.0 | -42.0 | -27.3 | -31 -3 -3 -63 |
| casing/brass_hard | 8 | 0.89 | -22.9 | -1.0 | -33.0 | -10.1 | -66 -40 -9 -1 |
| casing/brass_metal | 8 | 1.03 | -19.8 | -1.0 | -32.0 | -12.2 | -38 -4 -4 -7 |
| casing/brass_soft | 6 | 0.09 | -18.1 | -1.0 | -45.0 | -26.9 | -19 -2 -5 -34 |
| casing/brass_wood | 8 | 0.90 | -17.6 | -1.0 | -35.0 | -17.4 | -20 -1 -11 -12 |
| casing/hull_hard | 8 | 0.38 | -17.0 | -1.0 | -34.0 | -17.0 | -24 -2 -6 -17 |
| casing/hull_soft | 5 | 0.20 | -15.9 | -1.0 | -45.0 | -29.1 | -26 -1 -7 -37 |
| door/glass_close | 4 | 0.55 | -12.8 | -1.5 | -25.0 | -12.2 | -4 -3 -11 -26 |
| door/glass_creak | 4 | 1.10 | -15.2 | -1.5 | -33.0 | -17.8 | -24 -3 -4 -43 |
| door/glass_handle | 4 | 0.16 | -13.4 | -1.5 | -30.0 | -16.6 | -9 -2 -6 -43 |
| door/glass_locked | 4 | 0.43 | -11.9 | -1.5 | -25.0 | -13.1 | -4 -4 -7 -13 |
| door/glass_open | 4 | 0.80 | -12.0 | -1.5 | -28.0 | -16.0 | -4 -4 -10 -34 |
| door/glass_slam | 4 | 0.80 | -9.3 | -1.5 | -17.0 | -7.7 | -4 -3 -10 -22 |
| door/hospital_close | 4 | 0.41 | -12.1 | -1.5 | -22.0 | -9.9 | -5 -4 -6 -22 |
| door/hospital_creak | 4 | 1.24 | -15.3 | -1.5 | -27.0 | -11.7 | -36 -11 -1 -14 |
| door/hospital_handle | 4 | 0.43 | -13.5 | -1.5 | -27.0 | -13.5 | -7 -12 -5 -10 |
| door/hospital_locked | 4 | 0.52 | -12.1 | -1.5 | -24.0 | -11.9 | -6 -8 -4 -8 |
| door/hospital_open | 4 | 0.83 | -12.8 | -1.5 | -25.0 | -12.2 | -8 -3 -6 -18 |
| door/hospital_slam | 4 | 0.56 | -9.9 | -1.5 | -14.0 | -4.1 | -5 -3 -11 -22 |
| door/metal_close | 4 | 1.02 | -6.9 | -1.5 | -19.0 | -12.1 | -2 -6 -11 -18 |
| door/metal_creak | 4 | 1.49 | -11.5 | -1.5 | -26.0 | -14.5 | -44 -1 -7 -40 |
| door/metal_handle | 4 | 0.31 | -14.5 | -1.5 | -25.0 | -10.5 | -9 -7 -5 -11 |
| door/metal_locked | 4 | 0.57 | -10.9 | -1.5 | -22.0 | -11.1 | -5 -6 -5 -15 |
| door/metal_open | 4 | 0.90 | -12.0 | -1.5 | -23.0 | -11.0 | -5 -4 -7 -18 |
| door/metal_slam | 4 | 1.40 | -7.3 | -1.5 | -11.0 | -3.7 | -2 -6 -10 -22 |
| door/swing_close | 4 | 1.12 | -12.2 | -1.5 | -24.0 | -11.8 | -3 -3 -15 -43 |
| door/swing_open | 4 | 1.44 | -11.4 | -1.5 | -25.0 | -13.6 | -4 -3 -10 -32 |
| door/swing_push | 4 | 0.35 | -10.1 | -1.5 | -27.0 | -16.9 | -4 -3 -13 -37 |
| door/swing_slam | 4 | 1.23 | -10.2 | -1.5 | -16.0 | -5.8 | -2 -5 -14 -23 |
| door/wood_close | 5 | 0.46 | -14.9 | -1.5 | -23.0 | -8.1 | -4 -6 -7 -17 |
| door/wood_creak | 5 | 1.37 | -17.4 | -1.5 | -28.0 | -10.6 | -33 -7 -1 -21 |
| door/wood_handle | 4 | 0.30 | -12.8 | -1.5 | -28.0 | -15.2 | -11 -7 -7 -16 |
| door/wood_locked | 4 | 0.39 | -11.5 | -1.5 | -24.0 | -12.5 | -6 -7 -6 -12 |
| door/wood_open | 4 | 0.72 | -14.0 | -1.5 | -26.0 | -12.0 | -5 -3 -8 -20 |
| door/wood_slam | 5 | 0.59 | -9.9 | -1.5 | -14.0 | -4.1 | -3 -4 -12 -22 |
| foley/cloth_far | 6 | 0.34 | -12.8 | -1.5 | -39.0 | -26.2 | -13 -6 -4 -12 |
| foley/cloth_heavy | 6 | 0.47 | -12.3 | -1.5 | -38.0 | -25.7 | -8 -5 -4 -13 |
| foley/cloth_light | 8 | 0.30 | -12.7 | -1.5 | -44.0 | -31.3 | -15 -6 -4 -10 |
| foley/draw | 4 | 0.44 | -9.8 | -1.5 | -30.0 | -20.2 | -12 -7 -3 -7 |
| foley/fall_hard | 6 | 0.70 | -8.7 | -1.0 | -21.0 | -12.3 | -1 -6 -15 -31 |
| foley/fall_soft | 6 | 0.70 | -9.1 | -1.0 | -25.0 | -15.9 | -1 -7 -24 -66 |
| foley/gear_far | 6 | 0.26 | -9.9 | -1.5 | -37.0 | -27.1 | -19 -12 -3 -5 |
| foley/holster | 4 | 0.49 | -12.6 | -1.5 | -31.0 | -18.4 | -8 -5 -6 -10 |
| foley/pickup | 4 | 0.38 | -13.3 | -1.5 | -27.0 | -13.7 | -15 -9 -2 -6 |
| foley/pin | 3 | 0.24 | -13.0 | -1.5 | -27.0 | -14.0 | -22 -14 -2 -5 |
| foley/pouch | 4 | 0.46 | -13.6 | -1.5 | -29.0 | -15.4 | -13 -6 -4 -6 |
| foley/rattle | 5 | 0.34 | -13.0 | -1.5 | -30.0 | -17.0 | -17 -10 -3 -5 |
| foley/tear | 3 | 0.64 | -14.1 | -1.5 | -28.0 | -13.9 | -18 -9 -2 -6 |
| foley/throw | 3 | 0.38 | -10.4 | -1.5 | -28.0 | -17.6 | -14 -4 -4 -8 |
| foley/vault | 3 | 0.60 | -9.9 | -1.5 | -25.0 | -15.1 | -4 -4 -8 -14 |
| foley/wrap | 3 | 1.34 | -11.7 | -1.5 | -30.0 | -18.3 | -14 -5 -4 -8 |
| glass/crack | 5 | 0.60 | -8.7 | -1.0 | -20.0 | -11.3 | -19 -10 -6 -5 |
| glass/debris | 7 | 0.53 | -11.9 | -1.0 | -30.0 | -18.1 | -30 -19 -6 -2 |
| glass/shatter | 7 | 2.69 | -6.7 | -1.0 | -14.0 | -7.3 | -16 -9 -5 -3 |
| handling/bolt_back_ar | 4 | 0.15 | -18.1 | -1.5 | -23.0 | -4.9 | -42 -9 -2 -7 |
| handling/bolt_back_pst | 4 | 0.18 | -17.1 | -1.5 | -23.0 | -5.9 | -37 -21 -2 -5 |
| handling/bolt_back_smg | 4 | 0.17 | -17.9 | -1.5 | -23.0 | -5.1 | -40 -22 -2 -5 |
| handling/bolt_release_ar | 5 | 0.19 | -17.5 | -1.5 | -20.0 | -2.5 | -42 -22 -3 -3 |
| handling/bolt_release_pst | 4 | 0.15 | -17.6 | -1.5 | -21.0 | -3.4 | -50 -28 -6 -1 |
| handling/bolt_release_smg | 4 | 0.15 | -17.7 | -1.5 | -20.0 | -2.3 | -43 -24 -3 -3 |
| handling/dry_ar | 4 | 0.14 | -18.0 | -1.5 | -26.0 | -8.0 | -46 -30 -7 -1 |
| handling/dry_pst | 4 | 0.11 | -17.9 | -1.5 | -26.0 | -8.1 | -51 -25 -6 -2 |
| handling/dry_sg | 4 | 0.14 | -15.8 | -1.5 | -26.0 | -10.2 | -41 -26 -8 -1 |
| handling/dry_smg | 4 | 0.11 | -17.9 | -1.5 | -26.0 | -8.1 | -42 -23 -4 -3 |
| handling/mag_drop_hard | 5 | 0.37 | -14.5 | -1.5 | -27.0 | -12.5 | -8 -3 -5 -17 |
| handling/mag_drop_metal | 5 | 0.63 | -10.6 | -1.5 | -27.0 | -16.4 | -13 -3 -4 -12 |
| handling/mag_drop_soft | 5 | 0.38 | -14.0 | -1.5 | -34.0 | -20.0 | -2 -6 -10 -45 |
| handling/mag_drop_wood | 5 | 0.38 | -15.4 | -1.5 | -28.0 | -12.6 | -4 -4 -8 -17 |
| handling/mag_guide_ar | 4 | 0.09 | -15.1 | -1.5 | -31.0 | -15.9 | -39 -12 -2 -6 |
| handling/mag_guide_pst | 4 | 0.05 | -18.8 | -1.5 | -31.0 | -12.2 | -23 -5 -3 -11 |
| handling/mag_guide_smg | 4 | 0.09 | -18.4 | -1.5 | -31.0 | -12.6 | -26 -10 -4 -6 |
| handling/mag_in_ar | 4 | 0.20 | -18.5 | -1.5 | -22.0 | -3.5 | -6 -10 -6 -8 |
| handling/mag_in_pst | 4 | 0.12 | -17.2 | -1.5 | -22.0 | -4.8 | -33 -16 -3 -3 |
| handling/mag_in_sg | 4 | 0.38 | -16.3 | -1.5 | -22.0 | -5.7 | -29 -8 -1 -9 |
| handling/mag_in_smg | 4 | 0.16 | -18.8 | -1.5 | -22.0 | -3.2 | -35 -19 -2 -4 |
| handling/mag_out_ar | 4 | 0.31 | -15.1 | -1.5 | -26.0 | -10.9 | -35 -8 -3 -6 |
| handling/mag_out_pst | 4 | 0.25 | -20.8 | -1.5 | -26.0 | -5.2 | -38 -20 -6 -1 |
| handling/mag_out_smg | 4 | 0.26 | -22.5 | -1.5 | -26.0 | -3.5 | -36 -20 -4 -2 |
| handling/mag_release_ar | 4 | 0.08 | -16.5 | -1.5 | -31.0 | -14.5 | -33 -4 -3 -11 |
| handling/mag_release_pst | 4 | 0.06 | -20.8 | -1.5 | -31.0 | -10.2 | -41 -22 -6 -1 |
| handling/mag_release_smg | 4 | 0.07 | -23.0 | -1.5 | -31.0 | -8.0 | -44 -23 -9 -1 |
| handling/pump_back_sg | 4 | 0.17 | -14.1 | -1.5 | -20.0 | -5.9 | -35 -15 -3 -3 |
| handling/pump_far | 4 | 0.40 | -15.4 | -1.5 | -22.0 | -6.6 | -31 -14 -1 -8 |
| handling/pump_forward_sg | 4 | 0.23 | -14.7 | -1.5 | -19.0 | -4.3 | -33 -16 -2 -4 |
| handling/reload_ar | 3 | 2.04 | -18.0 | -1.5 | -25.0 | -7.0 | -7 -9 -3 -9 |
| handling/reload_pst | 3 | 1.48 | -17.2 | -1.5 | -25.0 | -7.8 | -28 -12 -2 -4 |
| handling/reload_sg | 3 | 3.21 | -16.1 | -1.5 | -25.0 | -8.9 | -29 -14 -1 -6 |
| handling/reload_smg | 3 | 1.79 | -18.6 | -1.5 | -25.0 | -6.4 | -31 -15 -2 -6 |
| handling/selector_ar | 4 | 0.10 | -19.9 | -1.5 | -31.0 | -11.1 | -54 -25 -5 -2 |
| handling/selector_pst | 4 | 0.09 | -20.3 | -1.5 | -31.0 | -10.7 | -39 -15 -2 -6 |
| handling/selector_sg | 4 | 0.09 | -19.6 | -1.5 | -31.0 | -11.4 | -42 -18 -2 -4 |
| handling/selector_smg | 4 | 0.08 | -20.6 | -1.5 | -31.0 | -10.4 | -50 -27 -6 -1 |
| handling/shell_in_sg | 4 | 0.17 | -18.2 | -1.5 | -24.0 | -5.8 | -31 -22 -4 -3 |
| handling/shell_touch_sg | 4 | 0.08 | -18.5 | -1.5 | -30.0 | -11.5 | -39 -14 -2 -6 |
| impact/carpet | 6 | 0.13 | -13.1 | -1.0 | -26.0 | -12.9 | -1 -9 -12 -39 |
| impact/concrete | 6 | 0.62 | -12.1 | -1.0 | -20.0 | -7.9 | -8 -2 -9 -13 |
| impact/crack | 6 | 0.12 | -20.9 | -1.0 | -15.0 | +5.9 | -20 -6 -3 -6 |
| impact/fabric | 6 | 0.22 | -11.3 | -1.0 | -26.0 | -14.7 | -4 -4 -8 -17 |
| impact/flesh | 6 | 0.22 | -10.1 | -1.0 | -28.0 | -17.9 | -4 -6 -6 -13 |
| impact/glass | 6 | 0.59 | -8.2 | -1.0 | -21.0 | -12.8 | -26 -18 -4 -3 |
| impact/metal | 6 | 0.55 | -9.8 | -1.0 | -19.0 | -9.2 | -14 -7 -3 -10 |
| impact/own_hit | 5 | 0.22 | -9.8 | -1.0 | -17.0 | -7.2 | -1 -10 -10 -29 |
| impact/paper | 6 | 0.55 | -12.9 | -1.0 | -26.0 | -13.1 | -28 -9 -4 -4 |
| impact/plaster | 6 | 0.78 | -11.6 | -1.0 | -22.0 | -10.4 | -2 -8 -7 -17 |
| impact/plastic | 6 | 0.37 | -15.8 | -1.0 | -23.0 | -7.2 | -25 -2 -4 -17 |
| impact/ricochet | 7 | 0.59 | -12.4 | -1.0 | -25.0 | -12.6 | -36 -21 -1 -6 |
| impact/soil | 6 | 0.89 | -12.3 | -1.0 | -25.0 | -12.7 | -2 -7 -7 -28 |
| impact/stone | 6 | 0.57 | -14.4 | -1.0 | -20.0 | -5.6 | -12 -2 -6 -10 |
| impact/tile | 6 | 0.68 | -11.3 | -1.0 | -20.0 | -8.7 | -15 -15 -3 -4 |
| impact/vinyl | 6 | 0.38 | -11.6 | -1.0 | -23.0 | -11.4 | -5 -2 -12 -26 |
| impact/wet | 6 | 0.70 | -10.6 | -1.0 | -23.0 | -12.4 | -7 -2 -8 -11 |
| impact/whizz | 7 | 0.18 | -10.8 | -1.0 | -21.0 | -10.2 | -45 -26 -3 -4 |
| impact/wood | 6 | 0.43 | -11.3 | -1.0 | -21.0 | -9.7 | -9 -6 -4 -13 |
| music/failure | 1 | 6.50 | -13.0 | -3.0 | -28.0 | -15.0 | -1 -8 -46 -85 |
| music/menu | 1 | 96.00 | -17.9 | -3.0 | -28.0 | -10.1 | -2 -4 -18 -64 |
| music/success | 1 | 6.50 | -11.8 | -3.0 | -28.0 | -16.2 | -4 -2 -23 -70 |
| object/curtain | 4 | 1.10 | -10.8 | -1.5 | -28.0 | -17.2 | -14 -8 -3 -6 |
| object/curtain_brush | 4 | 0.53 | -13.7 | -1.5 | -35.0 | -21.3 | -11 -4 -3 -14 |
| object/decoy | 5 | 0.57 | -13.2 | -1.0 | -20.0 | -6.8 | -30 -2 -4 -22 |
| object/device_hard | 5 | 0.25 | -11.3 | -1.0 | -21.0 | -9.7 | -21 -2 -4 -15 |
| object/device_soft | 5 | 0.12 | -10.7 | -1.0 | -30.0 | -19.3 | -20 -1 -9 -38 |
| object/drawer_close | 5 | 1.17 | -16.6 | -1.5 | -24.0 | -7.4 | -6 -4 -10 -18 |
| object/drawer_open | 4 | 1.16 | -12.6 | -1.5 | -26.0 | -13.4 | -7 -2 -10 -22 |
| object/flash | 3 | 2.03 | -9.8 | -0.6 | -7.0 | +2.8 | -1 -8 -12 -17 |
| object/knock_ceramic | 5 | 0.14 | -13.8 | -1.0 | -24.0 | -10.2 | -23 -4 -3 -36 |
| object/knock_glass | 5 | 0.24 | -10.9 | -1.0 | -26.0 | -15.1 | -33 -14 0 -20 |
| object/knock_metal | 5 | 0.50 | -9.6 | -1.0 | -24.0 | -14.4 | -9 -5 -12 -24 |
| object/knock_paper | 5 | 0.12 | -13.1 | -1.0 | -32.0 | -18.9 | -16 -3 -4 -14 |
| object/knock_plastic | 5 | 0.12 | -16.6 | -1.0 | -27.0 | -10.4 | -23 -1 -10 -24 |
| object/knock_soft | 5 | 0.26 | -8.0 | -1.0 | -31.0 | -23.0 | -3 -3 -16 -55 |
| object/knock_wood | 5 | 0.26 | -14.9 | -1.0 | -24.0 | -9.1 | -6 -4 -6 -20 |
| object/switch | 4 | 0.13 | -19.8 | -1.5 | -25.0 | -5.2 | -8 -4 -8 -6 |
| object/torch_off | 3 | 0.09 | -22.8 | -1.5 | -25.0 | -2.2 | -42 -4 -7 -4 |
| object/torch_on | 3 | 0.09 | -23.3 | -1.5 | -24.0 | -0.7 | -38 -8 -6 -2 |
| steps/carpet_run | 8 | 0.21 | -13.5 | -2.0 | -29.0 | -15.5 | -5 -5 -6 -12 |
| steps/carpet_run_own | 8 | 0.21 | -13.0 | -2.0 | -33.0 | -20.0 | -5 -4 -6 -20 |
| steps/carpet_soft | 8 | 0.34 | -14.0 | -2.0 | -44.0 | -30.0 | -7 -3 -6 -29 |
| steps/carpet_soft_own | 8 | 0.34 | -13.9 | -2.0 | -49.0 | -35.1 | -7 -3 -6 -37 |
| steps/carpet_walk | 8 | 0.27 | -13.6 | -2.0 | -34.5 | -20.9 | -7 -4 -5 -15 |
| steps/carpet_walk_own | 8 | 0.26 | -13.1 | -2.0 | -40.0 | -26.9 | -6 -3 -5 -23 |
| steps/concrete_run | 8 | 0.20 | -18.0 | -2.0 | -23.0 | -5.0 | -6 -2 -11 -22 |
| steps/concrete_run_own | 8 | 0.20 | -17.6 | -2.0 | -27.0 | -9.4 | -5 -2 -17 -35 |
| steps/concrete_soft | 8 | 0.35 | -15.9 | -2.0 | -38.0 | -22.1 | -9 -1 -10 -32 |
| steps/concrete_soft_own | 8 | 0.34 | -16.1 | -2.0 | -43.0 | -26.9 | -7 -2 -12 -36 |
| steps/concrete_walk | 8 | 0.26 | -18.2 | -2.0 | -28.5 | -10.3 | -7 -1 -11 -24 |
| steps/concrete_walk_own | 8 | 0.27 | -17.9 | -2.0 | -34.0 | -16.1 | -6 -1 -17 -38 |
| steps/glass_run | 8 | 0.34 | -13.6 | -2.0 | -21.5 | -7.9 | -9 -4 -8 -6 |
| steps/glass_run_own | 8 | 0.34 | -16.8 | -2.0 | -25.5 | -8.7 | -6 -8 -6 -5 |
| steps/glass_soft | 8 | 0.35 | -16.1 | -2.0 | -36.5 | -20.4 | -12 -1 -9 -15 |
| steps/glass_soft_own | 8 | 0.35 | -16.9 | -2.0 | -41.5 | -24.6 | -7 -3 -6 -11 |
| steps/glass_walk | 8 | 0.34 | -15.1 | -2.0 | -30.0 | -14.9 | -11 -3 -8 -7 |
| steps/glass_walk_own | 8 | 0.34 | -17.1 | -2.0 | -32.5 | -15.4 | -6 -6 -6 -6 |
| steps/metal_run | 8 | 0.42 | -13.2 | -2.0 | -20.5 | -7.3 | -4 -3 -10 -25 |
| steps/metal_run_own | 8 | 0.42 | -12.9 | -2.0 | -24.5 | -11.6 | -4 -3 -11 -32 |
| steps/metal_soft | 8 | 0.47 | -17.8 | -2.0 | -35.5 | -17.7 | -5 -3 -7 -34 |
| steps/metal_soft_own | 8 | 0.47 | -17.2 | -2.0 | -40.5 | -23.3 | -5 -3 -9 -38 |
| steps/metal_walk | 8 | 0.42 | -15.2 | -2.0 | -26.0 | -10.8 | -5 -3 -8 -26 |
| steps/metal_walk_own | 8 | 0.42 | -13.8 | -2.0 | -31.5 | -17.7 | -5 -2 -10 -34 |
| steps/soil_run | 8 | 0.21 | -15.3 | -2.0 | -25.0 | -9.7 | -3 -4 -16 -23 |
| steps/soil_run_own | 8 | 0.21 | -13.9 | -2.0 | -29.0 | -15.1 | -1 -7 -20 -34 |
| steps/soil_soft | 8 | 0.34 | -14.9 | -2.0 | -40.0 | -25.1 | -3 -3 -15 -36 |
| steps/soil_soft_own | 8 | 0.33 | -13.2 | -2.0 | -45.0 | -31.8 | -2 -6 -17 -43 |
| steps/soil_walk | 8 | 0.27 | -14.7 | -2.0 | -30.5 | -15.8 | -3 -4 -15 -25 |
| steps/soil_walk_own | 8 | 0.26 | -14.2 | -2.0 | -36.0 | -21.8 | -2 -6 -21 -38 |
| steps/tile_run | 8 | 0.21 | -17.2 | -2.0 | -23.5 | -6.3 | -7 -2 -10 -29 |
| steps/tile_run_own | 8 | 0.20 | -19.1 | -2.0 | -27.5 | -8.4 | -3 -5 -9 -26 |
| steps/tile_soft | 8 | 0.35 | -17.0 | -2.0 | -38.5 | -21.5 | -11 -1 -9 -33 |
| steps/tile_soft_own | 8 | 0.34 | -17.5 | -2.0 | -43.5 | -26.0 | -6 -3 -7 -30 |
| steps/tile_walk | 8 | 0.26 | -17.9 | -2.0 | -29.0 | -11.1 | -9 -1 -10 -31 |
| steps/tile_walk_own | 8 | 0.26 | -20.1 | -2.0 | -34.5 | -14.4 | -4 -4 -8 -28 |
| steps/vinyl_run | 8 | 0.20 | -20.8 | -2.0 | -24.5 | -3.7 | -5 -3 -10 -20 |
| steps/vinyl_run_own | 8 | 0.20 | -18.0 | -2.0 | -28.5 | -10.5 | -8 -1 -13 -29 |
| steps/vinyl_soft | 8 | 0.35 | -14.7 | -2.0 | -39.5 | -24.8 | -12 -1 -8 -29 |
| steps/vinyl_soft_own | 8 | 0.33 | -15.9 | -2.0 | -44.5 | -28.6 | -14 -1 -10 -36 |
| steps/vinyl_walk | 8 | 0.26 | -21.5 | -2.0 | -30.0 | -8.5 | -7 -2 -10 -22 |
| steps/vinyl_walk_own | 8 | 0.26 | -18.4 | -2.0 | -35.5 | -17.1 | -10 -1 -13 -32 |
| steps/wet_run | 8 | 0.40 | -16.5 | -2.0 | -22.0 | -5.5 | -7 -3 -6 -13 |
| steps/wet_run_own | 8 | 0.40 | -16.6 | -2.0 | -26.0 | -9.4 | -6 -2 -8 -17 |
| steps/wet_soft | 8 | 0.40 | -15.9 | -2.0 | -37.0 | -21.1 | -9 -1 -10 -24 |
| steps/wet_soft_own | 8 | 0.40 | -15.6 | -2.0 | -42.0 | -26.4 | -7 -2 -12 -26 |
| steps/wet_walk | 8 | 0.40 | -17.1 | -2.0 | -27.5 | -10.4 | -8 -2 -8 -16 |
| steps/wet_walk_own | 8 | 0.40 | -17.5 | -2.0 | -33.0 | -15.5 | -7 -2 -11 -20 |
| steps/wood_run | 8 | 0.21 | -16.2 | -2.0 | -23.0 | -6.8 | -6 -2 -13 -29 |
| steps/wood_run_own | 8 | 0.20 | -14.1 | -2.0 | -27.0 | -12.9 | -9 -1 -22 -46 |
| steps/wood_soft | 8 | 0.34 | -13.8 | -2.0 | -38.0 | -24.2 | -10 -1 -12 -35 |
| steps/wood_soft_own | 8 | 0.34 | -13.9 | -2.0 | -43.0 | -29.1 | -11 -1 -18 -43 |
| steps/wood_walk | 8 | 0.26 | -17.1 | -2.0 | -28.5 | -11.4 | -8 -1 -12 -32 |
| steps/wood_walk_own | 8 | 0.26 | -14.9 | -2.0 | -34.0 | -19.1 | -11 0 -22 -50 |
| ui/back | 4 | 0.06 | -20.5 | -3.0 | -31.0 | -10.5 | -26 -1 -8 -18 |
| ui/error | 3 | 0.15 | -17.8 | -3.0 | -29.0 | -11.2 | -14 0 -16 -55 |
| ui/move | 5 | 0.02 | -24.5 | -3.0 | -36.0 | -11.5 | -32 -10 -1 -12 |
| ui/select | 4 | 0.07 | -20.0 | -3.0 | -29.0 | -9.0 | -27 -1 -8 -19 |
| ui/start | 1 | 1.02 | -14.6 | -2.0 | -26.0 | -11.4 | -4 -3 -13 -22 |
| ui/tick | 5 | 0.01 | -23.1 | -3.0 | -34.0 | -10.9 | -37 -19 0 -10 |
| voice/alert | 6 | 0.43 | -7.6 | -1.0 | -24.0 | -16.4 | -13 -1 -11 -24 |
| voice/breath | 6 | 0.96 | -9.1 | -1.0 | -34.0 | -24.9 | -22 -3 -5 -24 |
| voice/death | 5 | 1.44 | -5.8 | -1.0 | -20.0 | -14.2 | -17 -2 -12 -32 |
| voice/effort | 6 | 0.41 | -8.1 | -1.0 | -24.0 | -15.9 | -11 -1 -15 -29 |
| voice/heartbeat | 4 | 0.40 | -11.8 | -2.0 | -30.0 | -18.2 | 0 -22 -66 -86 |
| voice/own_calm | 4 | 2.39 | -7.2 | -1.0 | -40.0 | -32.8 | -34 -5 -2 -27 |
| voice/own_death | 3 | 2.60 | -6.0 | -1.0 | -20.0 | -14.0 | -9 -2 -11 -30 |
| voice/own_hit | 5 | 0.32 | -5.3 | -1.0 | -22.0 | -16.7 | -14 0 -16 -39 |
| voice/own_hurt | 5 | 1.34 | -9.4 | -1.0 | -28.0 | -18.6 | -18 -5 -4 -21 |
| voice/own_strained | 5 | 1.13 | -8.9 | -1.0 | -29.0 | -20.1 | -13 -2 -6 -25 |
| voice/pain | 8 | 0.39 | -6.2 | -1.0 | -20.0 | -13.8 | -12 -2 -13 -26 |
| voice/quiet | 6 | 0.37 | -13.7 | -1.0 | -30.0 | -16.3 | -8 -2 -21 -42 |
| voice/radio | 6 | 0.66 | -6.6 | -1.0 | -31.0 | -24.4 | -22 -2 -6 -19 |
| voice/signal | 6 | 0.20 | -20.1 | -1.0 | -29.0 | -8.9 | -40 -24 -2 -12 |
| voice/tinnitus | 1 | 8.00 | -11.8 | -9.0 | -34.0 | -22.2 | -90 -90 -17 0 |
| weapons/halden6/far | 4 | 1.90 | -10.1 | -1.0 | -21.0 | -10.9 | -6 -2 -12 -42 |
| weapons/halden6/near | 6 | 0.47 | -12.2 | -0.6 | -11.0 | +1.2 | -4 -4 -8 -18 |
| weapons/halden6/own | 6 | 0.47 | -13.2 | -0.6 | -9.5 | +3.7 | -4 -4 -8 -17 |
| weapons/halden6/tail_corridor | 3 | 1.88 | -10.0 | -1.0 | -14.0 | -4.0 | -4 -4 -9 -24 |
| weapons/halden6/tail_large | 3 | 2.58 | -8.7 | -1.0 | -16.0 | -7.3 | -4 -4 -8 -25 |
| weapons/halden6/tail_medium | 3 | 1.43 | -9.0 | -1.0 | -15.5 | -6.5 | -4 -4 -8 -24 |
| weapons/halden6/tail_outdoor | 3 | 3.06 | -9.6 | -1.0 | -21.5 | -11.9 | -8 -2 -9 -35 |
| weapons/halden6/tail_small | 3 | 1.03 | -9.1 | -1.0 | -14.5 | -5.4 | -6 -3 -6 -21 |
| weapons/kitec/far | 4 | 1.90 | -9.9 | -1.0 | -22.0 | -12.1 | -6 -2 -11 -43 |
| weapons/kitec/near | 6 | 0.44 | -12.5 | -0.6 | -12.0 | +0.5 | -5 -4 -6 -16 |
| weapons/kitec/own | 6 | 0.44 | -12.8 | -0.6 | -10.5 | +2.3 | -5 -4 -6 -16 |
| weapons/kitec/tail_corridor | 3 | 1.84 | -11.1 | -1.0 | -15.5 | -4.4 | -6 -3 -7 -21 |
| weapons/kitec/tail_large | 3 | 2.54 | -7.3 | -1.0 | -17.5 | -10.2 | -6 -3 -7 -23 |
| weapons/kitec/tail_medium | 3 | 1.40 | -9.7 | -1.0 | -17.0 | -7.3 | -7 -3 -6 -21 |
| weapons/kitec/tail_outdoor | 3 | 3.03 | -9.0 | -1.0 | -23.0 | -14.0 | -8 -2 -7 -35 |
| weapons/kitec/tail_small | 3 | 0.99 | -9.3 | -1.0 | -16.0 | -6.7 | -8 -3 -6 -20 |
| weapons/lode9/far | 4 | 1.90 | -10.9 | -1.0 | -24.0 | -13.1 | -6 -2 -9 -41 |
| weapons/lode9/near | 6 | 0.46 | -13.6 | -0.6 | -13.5 | +0.1 | -5 -4 -5 -16 |
| weapons/lode9/own | 6 | 0.46 | -14.7 | -0.6 | -12.0 | +2.7 | -5 -4 -5 -15 |
| weapons/lode9/tail_corridor | 3 | 1.86 | -10.1 | -1.0 | -17.5 | -7.4 | -6 -4 -5 -22 |
| weapons/lode9/tail_large | 3 | 2.56 | -7.3 | -1.0 | -19.5 | -12.2 | -7 -4 -5 -23 |
| weapons/lode9/tail_medium | 3 | 1.41 | -7.3 | -1.0 | -19.0 | -11.7 | -9 -3 -4 -22 |
| weapons/lode9/tail_outdoor | 3 | 3.06 | -10.6 | -1.0 | -25.0 | -14.4 | -9 -2 -6 -35 |
| weapons/lode9/tail_small | 3 | 1.01 | -10.5 | -1.0 | -18.0 | -7.5 | -8 -4 -4 -20 |
| weapons/orsk12/far | 4 | 1.90 | -11.7 | -1.0 | -20.0 | -8.3 | -4 -3 -10 -37 |
| weapons/orsk12/near | 6 | 0.50 | -10.8 | -0.6 | -10.0 | +0.8 | -3 -4 -8 -22 |
| weapons/orsk12/own | 6 | 0.50 | -11.6 | -0.6 | -8.5 | +3.1 | -3 -4 -8 -22 |
| weapons/orsk12/tail_corridor | 3 | 1.90 | -9.7 | -1.0 | -12.5 | -2.8 | -3 -5 -8 -25 |
| weapons/orsk12/tail_large | 3 | 2.60 | -7.6 | -1.0 | -14.5 | -6.9 | -5 -4 -7 -26 |
| weapons/orsk12/tail_medium | 3 | 1.45 | -7.9 | -1.0 | -14.0 | -6.1 | -4 -4 -7 -24 |
| weapons/orsk12/tail_outdoor | 3 | 3.10 | -9.4 | -1.0 | -20.0 | -10.6 | -8 -2 -8 -38 |
| weapons/orsk12/tail_small | 3 | 1.05 | -10.4 | -1.0 | -13.0 | -2.6 | -6 -4 -6 -23 |
| weapons/tern9/far | 4 | 1.90 | -8.7 | -1.0 | -34.0 | -25.3 | -4 -4 -9 -33 |
| weapons/tern9/near | 6 | 0.46 | -11.8 | -0.6 | -21.0 | -9.2 | -4 -11 -5 -8 |
| weapons/tern9/own | 6 | 0.46 | -12.3 | -0.6 | -19.0 | -6.7 | -4 -11 -5 -7 |
| weapons/tern9/tail_corridor | 3 | 1.86 | -9.2 | -1.0 | -25.5 | -16.3 | -3 -9 -6 -14 |
| weapons/tern9/tail_large | 3 | 2.56 | -7.4 | -1.0 | -27.5 | -20.1 | -2 -10 -6 -15 |
| weapons/tern9/tail_medium | 3 | 1.41 | -7.0 | -1.0 | -27.0 | -20.0 | -2 -10 -6 -14 |
| weapons/tern9/tail_outdoor | 3 | 3.06 | -10.7 | -1.0 | -33.0 | -22.3 | -2 -6 -7 -26 |
| weapons/tern9/tail_small | 3 | 1.01 | -8.4 | -1.0 | -26.0 | -17.6 | -4 -8 -4 -12 |
