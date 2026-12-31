extends RefCounted
## How much of its light a room keeps when the switch is off: what is baked into its walls, daylight, the lamps next door.
## Opponents see the player by it (MapRoot, RoomVolume.dark_light). Measured in pictures from the four corners of every room
## with a switch: qa/tools/map_switches.gd prints these lines. Measure again when lamps or the baked light have changed.
const SHARE := {
	&"residence": {hall = 0.99, guest2 = 0.95, kitchen = 0.94, dining = 0.88, wc = 0.77, laundry = 0.73, u_e = 0.71, mbath = 0.67, c3 = 0.58, u_n = 0.57, archive = 0.54, u_s = 0.36, wardrobe = 0.33, b_hall = 0.33, gbath = 0.32, garage = 0.11, utility = 0.09, scullery = 0.07, cloak = 0.05, storage = 0.02},
	&"ward17": {theatre = 0.91, wardB = 0.76, shop = 0.73, exam2 = 0.63, duty = 0.62, staff = 0.60, medst = 0.59, admin = 0.58, exam1 = 0.52, linen = 0.50, wc = 0.47, records = 0.46},
	&"level38": {board = 0.91, conf_a = 0.85, pantry = 0.78, exec_office = 0.75, conf_b = 0.74, elec = 0.58, office_4 = 0.54, security = 0.54, exec_back = 0.47, mech = 0.44, meet2 = 0.42, team = 0.39, meet3 = 0.36, print = 0.36, server = 0.34, archive = 0.31, wash = 0.12},
}
