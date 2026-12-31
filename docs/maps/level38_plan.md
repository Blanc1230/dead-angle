# LEVEL 38: plan
![Plan](level38_plan.png)

Drawn from `build/world/level38/map.json` by `tools/build_map level38 --only=plan`, so the picture always matches the built map. x runs east, z runs south, in metres; footprint 48.0 x 36.0 m. Floors at 0.0 and +4.25; the two stairs go down to a landing at -2.04 where the door to level 37 is locked.

## For the interface
| Value | |
|---|---|
| World rectangle of the drawing | x 0 to 48, z 0 to 36 |
| Scale and offset in `level38_plan.png` | 34 px per metre, margin 60 px, each storey sheet 1414 px high in the order 0.0, +4.25, -2.04; pixel x = 60 + x * 34, pixel y = sheet top + 130 + z * 34 |
| Storeys | main floor y 0.0 to 3.9, upper floor 4.25 to 7.4 (plant 7.9), stair landing -2.04 |
| North | -z, top of the picture. The sun stands 37 degrees south of west, 4.3 degrees high |
| Rooms, walls, doors, stairs | `rooms`, `walls`, `entities.doors`, `entities.stairs` in `build/world/level38/map.json` |

## The finished building in numbers
48 rooms, 52 doors, 100 glass panes beside the facade, 7 flights of stairs, about 1400 m2 of walkable floor. 6 player starts (both stair landings, the open lift car, service corridor, plant room, security room), 3 ways out (both stair landings and the open lift), 13 objective points, 88 opponent starts in twelve groups plus the wave entries, 348 cover points, 30 camera marks. The table of doors, starts and marks is `entities` in `map.json`.

## Idea
A concrete core of 18 x 17 m stands in the middle of a glass box, slightly to the north. Around it runs one continuous floor. The low sun enters from the west-south-west and crosses 20 m of desks, partitions and people before it reaches the core: the west and south are amber and exposed, the north and east lie in the shade of the core and are lit, half of them, by cool office light. The core itself is dark. Whoever crosses the floor changes from silhouette to lit figure to shadow three times in one circuit.

The core wall is the screen of this theatre. A person near the west windows throws a shadow of up to thirteen times their height; it lies across the desks and climbs the concrete at the end. Etched film on the partitions catches the same shadows from behind.

## Why each room is where it is
| Room | Reason |
|---|---|
| Lift lobby (`lobby`, 3.4 m wide) | Six lifts per floor, brushed steel leaves in black stone frames; one car stands open on the main floor. Runs through the core from north to south. To the south it ends in the sunset behind the reception desk, to the north in a lit meeting room seen through a dark passage and two layers of glass |
| Reception (`recep_low`, `recep`) | 3.3 m high under the gallery, then 7.4 m high at the glass: compression, release, city |
| Folded steel stair | Rises along the gallery edge, so one climbs with the light in the back and arrives in the middle of the gallery |
| Visitors' lounge (`hub`), meeting room 1 | Between the gates and the desks; visitors never cross the trading floor |
| Offices 1 to 3 | Best view, worst glare. Glass fronts with film, two inner doors: a second way behind the partitions |
| West open office (`west`, `west_n`) | Open slab 3.9 m high, steel beams, ducts, trays; print room as a free-standing oak box, planting and low storage break the view, so no point shows the whole floor |
| Conference room A | North-west corner, sun in the afternoon, two doors |
| Audit team room, meeting room 2, office 4 | North light, along the inner corridor; solid, transparent, frosted side by side |
| Conference room B | North-east corner, needs darkness: a slide is still projected |
| East open office with meeting room 3 | Hung ceiling 3.0 m, evening mode; the glass box is a small lit stage in the dark half |
| Pantry, lounge | South-east corner between reception and east office, smells away from the desks |
| Server room, archive | Windowless north part of the core, each with three doors |
| Security room | Beside the gates, door to reception and to the service corridor |
| Washroom | East side of the core, second door for the cleaners |
| Service corridors `mw`, `me` with risers | Behind the lifts, 1.4 m wide, hidden doors in the marble wall |
| Stairwells A and B | Opposite corners of the core, both join all levels |
| Gallery, board room, board library | Above the south-west corner, the last sun of the building |
| Executive reception, corner office, private suite | Above the south-east corner, away from the board |
| Plant, switch room | Above the north part of the core, louvres to the north, reached from both stairs |

## Loops (at least two routes between any two zones)
1. The ring round the core: west office, north corridor, east office, lounge, reception, visitors' lounge.
2. Through the core: lift lobby; service corridor west with the server room; service corridor east with the archive.
3. Offices 1, 2 and 3 through their inner doors, parallel to the south-west passage; meeting room 1 from the passage side and from the reception.
4. Audit room: from the west office and from the corridor. Office 4: from the corridor and from the east. Conference rooms: two doors each.
5. Upwards: reception stair, stairwell A, stairwell B. On the upper floor both service corridors join gallery, switch room and plant; the lift lobby joins gallery and switch room.
6. Board room, board library, gallery; executive reception, private suite, corner office.
7. Every partition can be shot out. Behind glass there is never only one way.

## Sightlines worth a photograph
| Mark | From, to | What it does |
|---|---|---|
| arrival | lift lobby, south | dark stone frame, desk as a silhouette, city |
| axis | lobby passage, north | a lit room with a running video call, seen through a dark one |
| wall | reception corner, north-west | shadows of mullions and people on pale marble, stair across it |
| overlook, gallery | gallery | the whole depth of the hall from above |
| west, westback | desks against and with the sun | silhouettes one way, lit faces the other |
| offices | south-west passage | four layers of film and glass |
| glassbox, east | dark office round a lit box | whoever is inside cannot see out |
| board, ante | upper south-west corner | last sun on walnut and books |
| server, service, mech | core and plant | status lights, dead tubes, louvres |

## Light at 17:35
Sun: one real-time directional light with four shadow cascades and soft penumbra, its bounces baked. Sky: baked from the evening panorama. Office light: baked area lights at 4300 K, the rows beside the glass dimmed to zero. Seventeen rooms have a wall switch with real-time lights: conference rooms, meeting rooms 2 and 3, office 4, audit room, server room, archive, security, washroom, pantry, print room, board room, corner office, private suite, plant, switch room. Screens stay on.

## Traces
At 17:30 a bell rang for a fire drill announced on leaflets all over the floor. Jackets hang on chairs, one chair lies on its back, coffee has run off a desk, a birthday cake lacks one slice, two lunches are half eaten, a telephone keeps ringing without sound on the third row, printouts lie in the tray, a pair of shoes stands in the reception. In meeting room 2 a call has been running for 52 minutes. In the private suite upstairs a suitcase was packed before the drill was announced.
