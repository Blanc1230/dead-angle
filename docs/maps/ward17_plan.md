# WARD 17: plan
![Plan](ward17_plan.png)

Drawn from `build/world/ward17/map.json` by `tools/build_map ward17 --only=plan`, so the picture always matches the built map. x runs east, z runs south, in metres. The block measures 58.0 x 15.9 m (x 0 to 58, z 8.6 to 24.5), with the entrance wing 58 x 30 m over all. Floors at -3.4, 0.0 and +3.4.

## For the interface
| Value | |
|---|---|
| World rectangle of the drawing | x -6.3 to 63.3, z -7.3 to 32.3 |
| Scale and offset in `ward17_plan.png` | 34 px per metre, margin 60 px, each storey sheet 1516 px high in the order 0.0, +3.4, -3.4; pixel x = 60 + (x + 6) * 34, pixel y = sheet top + 130 + (z + 7) * 34 |
| Storeys | basement y -3.4 to -0.3, ground 0.0 to 3.2 (waiting hall 4.2), ward floor 3.4 to 6.4 |
| North | -z, top of the picture |
| Rooms, walls, doors, stairs | `rooms`, `walls`, `entities.doors`, `entities.stairs` in `build/world/ward17/map.json` |

## The finished building in numbers
59 rooms and 6 outdoor areas, 83 doors, 28 bed curtains, 282 panes, 8 flights of stairs, about 1900 m2 of walkable floor. 6 player starts (three in the grounds, two at the end doors, one in the basement), 3 ways out, 12 objective points, 80 opponent starts in ten groups plus the wave entries, 491 cover points, 30 camera marks. The table of doors, starts and marks is `entities` in `map.json`.

## Idea
A racetrack hospital of the nineteen-sixties: outer rooms, a main corridor, a core of rooms without daylight, a second corridor behind them. The main corridor is one line of sight of 57 m, cut by two pairs of fire doors; its middle length steps 0.6 m to the south, so the walls jump at every door while the axis stays open. A single-storey entrance wing with a 4.2 m hall stands in front. Behind the wards the second corridor becomes a glazed veranda.

## Why each room is where it is
| Room | Reason |
|---|---|
| Ambulance bay, emergency entrance | Covered drive on the street side; one straight trolley route: bay, triage, main corridor, lifts |
| Waiting hall, reception | Beside the emergency entrance, overlooked by the counter; low aisle under the ward block, high hall in front of it |
| Examination 1 to 3 | Within 10 m of triage; two take daylight, the third lies in the core and is dark but for its lamp |
| Pharmacy, visitors' washroom | Face the waiting hall across the corridor; the hatch looks into the hall |
| Radiology with control room | Core, no windows wanted; lead glass between table and operator |
| Administration, staff room, records | Quiet end, north light |
| Sluice, linen, link corridor | Join the public corridor to the service side, dirty goods leave by the loading yard |
| Lifts and stair A | Two lifts on each of the two floors, stainless leaves in steel frames; one has stopped with its doors ajar in front of a dark shaft. Next to triage; stair B serves theatre, linen and yard |
| Wards A to D | Grouped round the nursing station: B opposite, C and D on its flanks behind wired glass, A round the corner |
| Theatre, scrub room, lobby | Dead quiet end of the ward floor, reached through two sets of doors; second way out to the veranda |
| Isolation, washroom, on-call room, medical store | Between the wards on the north side |
| Boiler, workshop, electrical room, store, air handling | Under the core, along the pipe corridor that joins both stairs |

## Loops (at least two routes between any two zones)
1. Main corridor, link or lift lobby, service corridor, sluice, pharmacy, examination 3, linen: seven cross connections between the two parallel corridors.
2. Ambulance bay, triage, waiting hall, forecourt; triage, examination 2, examination 1, main corridor; west door, forecourt.
3. Reception, administration, main corridor, aisle; staff room, records, main corridor; east door, yard, loading door, service corridor.
4. Ward corridor, ward C or station or ward D, veranda, lift lobby or washroom; theatre lobby, theatre, veranda.
5. Ward A, medical store; ward B, isolation; washroom, on-call room: inner doors that bypass the corridor.
6. Stair A and stair B join all three storeys. The basement has a corridor and, parallel to it, the row store, boiler, workshop, electrical room; the air handling plant has two doors.

## What the player never sees at once
| Place | What hides |
|---|---|
| Main corridor | light, dark, light: a lit hall in the middle, a black stretch with a leak, a last lamp; leaves of the fire doors stand in the view |
| Waiting hall | columns, seat rows, the down-stand beam between high and low part |
| Wards | curtains across and along; one bay in every ward is closed all round |
| Nursing station | counter 1.16 m high, wired glass on three sides: seen from everywhere, clear from nowhere |
| Radiology | frosted and lead glass, a lit control room next to a dark one |
| Theatre | hard pool of light on the table, dark tiles behind it |
| Basement | piers, boilers, box shelves; pipes keep the view low |

## Sightlines worth a photograph
| Mark | From, to | What it does |
|---|---|---|
| corridor | west door, east door | the whole length through two frames |
| beds | station, west | beds queued to the lifts, lit ward behind glass |
| veranda | west, east | twenty mullions against the first grey |
| exam3 | door, couch | one warm lamp in a green room |
| theatre | door, table | pool of light, tiles in the dark |
| waiting | hall, triage | clerestory, empty seats, vending machine as a second lamp |
| leak | east, west | exit sign, puddle, light far behind |
| station | ward corridor, glazed box | the only bright room of the floor |

## Light at 04:17
Tubes at 4200 to 4700 K, white balance 4350 K so they stay slightly cold; 57 of 117 ceiling lamps still have tubes that work, the rest hang dark. Three fail: main corridor east, ward corridor west, basement corridor east. Batteries and reading lamps are warm, exit signs green, windows blue-grey. Static sources are baked and hidden in play; one lamp per zone stays live so that people throw shadows. Twelve rooms have working wall switches: examination 1 and 2, administration, staff room, records, linen, visitors' washroom, ward B, medical store, on-call room, theatre, workshop.

## Traces
Beds queued head to tail towards the lifts; bed board with half the ticks missing, last entry 04:10; night roster with one name struck out and nobody written in; mug beside a running monitor; telephone off the hook at reception and at the station; three wheelchairs looking out for an ambulance, the ambulance standing outside with open doors; a wall of record boxes, the next ones on the truck; a radio talking in the staff room; wet floor signs round the leak; examination lamp and theatre lamp left on.
