class_name HeroPoses
#Measured from the sprite sheets: where the hero's sword hand is in each frame, and how long the
#poses of an attack last. Change these only when the sprites change.
#A hand is x and y in sprite pixels (a frame is 36x36), then an angle in degrees

const SPRITE_PIXEL = 10 #size of one sprite pixel in the sheets
const FRAME_SIZE = 360

#The angle is the sword's rotation. Measured with the sword arm on the left; the view from behind is mirrored
const HANDS = {
	"side": [
		Vector3(4, 21.5, 0), Vector3(4, 21.5, -4), Vector3(4, 22.5, 0), Vector3(4, 22.5, 4),
		Vector3(4, 21.5, 0), Vector3(4, 22.5, 0), Vector3(4, 21.5, 0), Vector3(4, 21.5, 0),
		Vector3(5, 11, 55), Vector3(4, 20.5, -45), Vector3(4, 24.5, -95), Vector3(29, 20.5, 110),
		Vector3(29, 22.5, 118), Vector3(29, 22.5, 126), Vector3(29, 22.5, 118), Vector3(4, 21.5, 0),
		Vector3(4, 22.5, 0), Vector3(4, 22.5, 0), Vector3(4, 21.5, 0), Vector3(4, 21.5, 0),
		Vector3(4, 22.5, 0), Vector3(4, 22.5, 0), Vector3(4, 21.5, 0), Vector3(4, 21.5, 0),
	],
	"front": [
		Vector3(5, 23.3, -80), Vector3(5, 23.3, -84), Vector3(5, 24.3, -80), Vector3(5, 24.3, -76),
		Vector3(5, 23.3, -80), Vector3(5, 23.3, -80), Vector3(5, 24.3, -80), Vector3(5, 23.3, -80),
		Vector3(5, 11, 40), Vector3(5, 26, -95), Vector3(12, 23.5, -165), Vector3(5, 21.3, -90),
		Vector3(5, 24.3, -80), Vector3(5, 25.3, -70), Vector3(5, 24.3, -80),
	],
	"back": [
		Vector3(4.5, 22, 0), Vector3(4.5, 22, -4), Vector3(4.5, 23, 0), Vector3(4.5, 23, 4),
		Vector3(4.5, 22, 0), Vector3(4.5, 23, 0), Vector3(4.5, 22, 0), Vector3(4.5, 22, 0),
		Vector3(4.5, 21, -50), Vector3(5, 11, 25), Vector3(5, 11, 80), Vector3(4.5, 20, -10),
		Vector3(4.5, 23, 0), Vector3(4.5, 24, 10), Vector3(4.5, 23, 0),
	],
}
#The green of his eyes in each frame: x of the left one, x of the right one, then y. From the side he looks to the left
const EYES = {
	"cleave_side": [Vector3i(10, 15, 13), Vector3i(9, 14, 14), Vector3i(9, 14, 14), Vector3i(9, 14, 13), Vector3i(9, 14, 12), Vector3i(10, 15, 12)],
	"cleave_front": [Vector3i(13, 18, 13), Vector3i(14, 19, 14), Vector3i(14, 19, 14), Vector3i(13, 18, 13), Vector3i(12, 17, 12), Vector3i(12, 17, 12)],
	"attack_front_slash": [Vector3i(13, 18, 11), Vector3i(13, 18, 12), Vector3i(13, 18, 12)],
	"idle_front": [Vector3i(13, 18, 11), Vector3i(13, 18, 12), Vector3i(13, 18, 12), Vector3i(13, 18, 11)],
	"run_front": [Vector3i(13, 18, 12), Vector3i(13, 18, 13), Vector3i(13, 18, 12), Vector3i(13, 18, 13)],
	"walk_front": [Vector3i(13, 18, 11), Vector3i(13, 18, 11), Vector3i(13, 18, 12), Vector3i(13, 18, 11)],
	"attack_side_slash": [Vector3i(11, 16, 11), Vector3i(11, 16, 12), Vector3i(11, 16, 12)],
	"idle_side": [Vector3i(11, 16, 11), Vector3i(11, 16, 12), Vector3i(11, 16, 12), Vector3i(11, 16, 11)],
	"run_side": [Vector3i(9, 14, 11), Vector3i(9, 14, 12), Vector3i(9, 14, 11), Vector3i(9, 14, 12)],
	"walk_side": [Vector3i(11, 16, 12), Vector3i(11, 16, 12), Vector3i(11, 16, 11), Vector3i(11, 16, 11), Vector3i(11, 16, 12), Vector3i(11, 16, 12), Vector3i(11, 16, 11), Vector3i(11, 16, 11)],
}

#first entry of each kind of animation in HANDS, matching the frames in Player.tscn
const FIRST_FRAME = {"idle": 0, "walk": 4, "attack": 8, "run": 11}
const SIDE_WALK = 16 #walking sideways has more frames, in a row of its own
const STEP_SPEED = 150.0 #the walking speed that row was drawn for

#The cleave is a quick draw: the sword is held back at the far hip while charging, then slashes backhand.
#Frames 0 to 2 are charging, 3 to 5 the slash. The angle is the direction the sword points in,
#clockwise from the right. Side is facing left
const CLEAVE_HANDS = {
	"side": [
		Vector3(17, 23, 10), Vector3(20, 24, 18), Vector3(20, 24, 18), Vector3(9, 23.5, 110),
		Vector3(3.5, 19.5, 180), Vector3(4, 14, 225),
	],
	"front": [
		Vector3(17, 23, -10), Vector3(20.5, 24, -18), Vector3(20.5, 24, -18), Vector3(13, 25, 100),
		Vector3(5.5, 23, 155), Vector3(3.5, 18.5, 195),
	],
	"back": [
		Vector3(13, 22, 170), Vector3(7.5, 23.5, 162), Vector3(7.5, 23.5, 162), Vector3(19, 13, 290),
		Vector3(27, 15.5, 335), Vector3(28.5, 19.5, 370),
	],
}
#the shockwave, seen from the front
const THRUST_UP = Vector3(5, 9, 90)
const THRUST_DOWN = Vector3(15.5, 23, 90)
const SWORD_ANGLE = 130 #degrees from where the sword art points to the right

#end time in seconds of each pose
const SWING_POSES = [0.04, 0.11, 0.22] #wind up, swing, follow through
const CLEAVE_POSES = [0.04, 0.1, 0.32]
const ARC_FRAMES = [0.07, 0.14, 0.19] #the white arc, which starts together with the swing
