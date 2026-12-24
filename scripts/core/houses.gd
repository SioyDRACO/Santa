class_name Houses
extends RefCounted
## What is in each house, as plain data. Measurements are metres from the house's bottom-left corner.
## Later on the random house builder will write dictionaries just like this one.

const FLOOR := 4.6

const MIA := {
	owner = "Mia", age = 6, width = 38.0,
	siding = Color("e8b45e"), roof = Color("8c4a48"), trim = Color("f3ead8"),
	escape = 24.0, chase = 5.0,
	# Up to a landing by the right wall, then back and up to the bedrooms.
	stairs = {foot = 30.8, turn = 34.6, mid = 2.3, top = 31.2},
	rooms = [
		{style = "living", x0 = 0.0, x1 = 19.0, level = 0}, {style = "kitchen", x0 = 19.0, x1 = 38.0, level = 0},
		{style = "bed", x0 = 0.0, x1 = 19.0, level = 1}, {style = "play", x0 = 19.0, x1 = 38.0, level = 1},
	],
	# model, x, y, z, turn, size. Nothing taller than a rug stands where Santa runs.
	props = [
		["fireplace", 1.6, 0, -2.35, 0, 1.1], ["logs", 0.45, 0, -2.3, 8, 0.95], ["puppy", 3.55, 0, -1.9, 16, 1.0], ["cuckoo", 3.4, 2.9, -2.85, 0, 1.2],
		["sofa", 6.6, 0, -2.25, 0, 1.15], ["throwrug", 7.1, 1.17, -2.36, 0, 1.05], ["lamp", 4.75, 0, -2.6, 0, 1.15], ["window", 6.6, 2.55, -2.88, 0, 1.15],
		["armchair", 10.1, 0, -2.25, -16, 1.1], ["yarn", 9.1, 0, -2.0, 0, 0.9], ["picture", 10.1, 2.75, -2.86, 0, 1.15],
		["tree", 14.7, 0, -2.0, 0, 1.3], ["gift_b", 16.4, 0, -2.5, 20, 1], ["gift_a", 13.05, 0, -2.5, -12, 0.9], ["rug", 12.9, 0.0, -0.6, 0, 1.35], ["poinsettia", 18.1, 0, -2.4, 0, 1.3],
		["poinsettia", 19.9, 0, -2.45, 0, 1.3], ["window", 21.4, 2.55, -2.88, 0, 1.0], ["counter", 24.2, 0, -2.45, 0, 1.08], ["shelf", 23.6, 2.05, -2.8, 0, 1.1], ["fridge", 27.1, 0, -2.45, 0, 1.12],
		["cocoa", 22.95, 1.03, -2.3, 30, 1.1], ["table", 29.2, 0, -2.1, 0, 1.05], ["gingerhouse", 29.35, 0.98, -2.1, -18, 1.0], ["picture", 29.2, 2.8, -2.86, 0, 1],
		["window", 36.4, 4.3, -2.88, 0, 1.15], ["nutcracker", 37.4, 2.3, -2.5, -14, 1.35], ["poinsettia", 35.5, 2.3, -2.55, 0, 1.1],
		["tent", 21.3, 4.6, -2.1, 0, 1.15], ["toyshelf", 24.9, 4.6, -2.6, 0, 1.1], ["window", 24.9, 7.1, -2.88, 0, 1.0], ["horse", 27.7, 4.6, -2.2, 20, 1.15], ["picture", 27.7, 7.2, -2.86, 0, 1.0], ["boots", 30.2, 4.6, -2.5, 12, 1.1], ["coatrack", 30.2, 6.75, -2.86, 0, 1],
		["bed", 7.1, 4.6, -0.95, 0, 1.12], ["nightstand", 4.8, 4.6, -1.5, 0, 1.1], ["window", 7.1, 7.1, -2.88, 0, 1.15], ["picture", 4.5, 7.1, -2.86, 0, 0.95], ["rug", 2.6, 4.6, -0.7, 0, 0.95],
		["bookshelf", 11.2, 4.6, -2.6, 0, 1.1], ["picture", 13.9, 7.1, -2.86, 0, 1.0], ["window", 17.4, 7.1, -2.88, 0, 1.0], ["throwrug", 15.2, 4.62, -2.3, 0, 1.0], ["cocoa", 5.0, 5.18, -1.6, 30, 0.9],
		# hung well apart, clear of the signs
		["snowflake", 4.3, 3.5, -1.9, 0, 1.1], ["paperstar", 11.3, 3.4, -1.9, 0, 1.0], ["snowflake", 14.2, 8.0, -1.9, 0, 1.1], ["paperstar", 4.4, 8.0, -1.9, 0, 1.0], ["snowflake", 27.4, 3.4, -1.8, 0, 1.1], ["snowflake", 24.0, 8.0, -1.9, 0, 1.1], ["paperstar", 33.2, 8.0, -1.4, 0, 1.2],
	],
	# small warm lights: x, y, z, reach, strength
	glows = [[4.75, 2.0, -1.9, 4.2, 1.5], [14.7, 1.7, -0.9, 4.6, 1.1], [24.0, 2.2, -1.7, 4.2, 1.0], [29.2, 1.9, -1.4, 3.4, 0.9], [36.2, 4.2, -1.0, 5.0, 1.3], [4.8, 6.0, -0.9, 4.0, 1.5], [21.3, 5.7, -1.1, 3.6, 1.3], [12.6, 7.6, -1.2, 4.4, 0.8], [27.7, 7.6, -1.2, 4.4, 0.8]],
	# where each kid wants their present, and where their letter hangs
	spots = [
		{who = "Mia", x = 12.9, y = 0.0, z = -0.55, letter = [11.75, 1.28, -1.5], stand = true},
		{who = "Leo", x = 28.4, y = 0.0, z = -0.45, letter = [27.1, 1.55, -1.93], stand = false},
		{who = "Sam", x = 2.6, y = 4.6, z = -0.65, letter = [1.6, 6.45, -2.42], stand = false},
	],
	# snow that has blown in under an open window: x, y
	drifts = [[21.9, 0.0], [36.4, 2.3], [17.5, 4.6]],
	cookies = [4.8, 5.18, -1.45],
	cat = [5.35, 1.18, -1.85],
	traps = [
		{kind = "train", x = 4.9, to = 10.4, y = 0.0}, {kind = "present", x = 16.2, y = 0.0, z = -0.35},
		{kind = "bucket", x = 20.4, y = 0.0}, {kind = "syrup", x = 23.2, y = 0.0}, {kind = "toaster", x = 25.35, y = 0.0, z = -2.3, top = 1.02},
		{kind = "cushion", x = 28.6, y = 4.6}, {kind = "glove", x = 24.4, y = 4.6, dir = 1}, {kind = "marbles", x = 21.2, y = 4.6},
		{kind = "vacuum", x = 10.6, to = 16.2, y = 4.6}, {kind = "bauble", x = 0.62, y = 4.6},
	],
	# things to pick up and throw
	toys = [["yarn", 18.4, 4.6], ["teddy", 8.95, 4.6], ["teddy", 18.6, 0.0]],
	bounces = [{x0 = 6.05, x1 = 8.2, y = 5.41, power = 10.2, kind = "bed"}],
	kids = [
		{who = "Mia", x = 5.4, y = 0.0, z = -1.05, rush = 3.15, lie = "front", face = -1.0, walk = []},
		{who = "Leo", x = 8.6, y = 0.0, z = -0.95, rush = 5.6, lie = "sit", face = -1.0, walk = [2.9, 4.4]},
		{who = "Sam", x = 6.5, y = 5.4, z = -0.95, rush = 0.0, lie = "back", face = 1.0, walk = [8.7, 10.2]},
	],
	# little candy canes, ten of which are worth a cookie: x, y
	candy = [[7.6, 2.4], [16.3, 1.9], [20.4, 2.1], [23.3, 1.6], [25.4, 0.9], [33.0, 2.2], [32.8, 4.5], [28.6, 7.1], [24.4, 6.9], [21.2, 6.4], [13.4, 7.0], [12.4, 6.8], [7.1, 7.6]],
}

const SLEEP_TALK := ["mmf... got you...", "broccoli is NOT a present...", "pull the lever...", "the cat did it...", "five more minutes...", "my beautiful trap...", "zzz... net... more net...", "no, Dad, the BIG bucket..."]
const ESCAPE_TALK := ["huh...? Santa...?", "I smell... cookies...", "is it... morning...?"]
## The wrong present comes flying back with one of these.
const WRONG := ["that is NOT a %s...", "I said %s...", "%s... it says %s... read the letter...", "no... no... %s..."]
const RIGHT := {"guitar": "so loud... so beautiful...", "dino": "rawr... best one...", "bike": "wheee... no hands..."}
const SNOWED := ["snow day...", "ooh... cold side of the pillow...", "who opened the window...", "brrr... more blankets..."]
const THIEF := ["finders keepers!", "it suits me!", "too slow, beardy!", "my head was COLD!", "ho ho ho! that's you!"]
## What Santa mutters once he can stand again.
const GRUMBLES := ["ow.", "every. single. year.", "I have a bad back!", "I could have been a dentist.", "worth it for the cookies.", "she is SIX.", "naughty list. all of them.", "elves never do this part."]
const QUIPS := {
	"glove": ["who gives a child this?", "ow. my everything."], "train": ["wrong platform.", "I missed the bell."], "toaster": ["not hungry!", "is that rye?"],
	"bucket": ["who turned off Christmas?", "nice echo in here."], "present": ["it SAID not a trap.", "I should read faster."], "vacuum": ["give those back!", "that cat is on my list."],
	"bauble": ["I am a rug now.", "I felt that in my beard."],
}
## And when he switches one off.
const SMUG := {"glove": "shh. bedtime.", "train": "end of the line.", "toaster": "no toast for you.", "syrup": "mmm. floor.", "marbles": "mine now.", "bucket": "not today.", "present": "stay.", "vacuum": "good kitty."}
const MISCHIEF := {
	"glove": "Boxed by a box", "train": "Hit by the 9:15 to Living Room", "bucket": "Beaten by a bucket", "toaster": "Defeated by breakfast", "time": "Everybody woke up", "hug": "Hugged into submission",
	"present": "Opened by a present", "vacuum": "Robbed by a cat", "bauble": "Ironed for Christmas",
}
## Front page: headline, the smaller line under it, and the story.
const HEADLINES := {
	"glove": ["Santa Boxed by a Box", "Box shows no regret", "\"It had a bow on it,\" said the victim. \"I trusted it.\" The box was questioned at the scene and said nothing, as boxes do. Neighbours describe it as quiet, square and well wrapped."],
	"present": ["Present Opens Santa", "The label said NOT A TRAP. It was a trap.", "Experts now believe that labels can lie. The spring inside is said to be very pleased with itself. Santa has asked for all presents to be labelled honestly, starting next year."],
	"train": ["Santa Hit by Tiny Train", "Train was on time, says train", "The 11:58 to Living Room ran exactly as planned. \"Please stand behind the yellow line,\" said the driver, who is four inches tall. Passengers faced delays of up to one Santa."],
	"bucket": ["Bucket 1, Santa 0", "He did not see it coming, or anything else", "Witnesses say he walked into two walls and apologised to a lamp. The bucket has retired from traps and is writing a book. It is expected to be mostly about water."],
	"toaster": ["Breakfast Fights Back", "Toaster refuses to answer questions", "It fired several times before anyone could find the jam. \"He was standing in my kitchen,\" the toaster is believed to have said. The toast was described as golden, and fast."],
	"vacuum": ["Cat Steals Santa's Trousers", "Cat has no plans to return them", "The cat was last seen leaving the kitchen at four miles an hour. The trousers are red, warm and roomy, and have already been slept on. Police say it is out of their hands. It is in the cat's."],
	"bauble": ["Santa Flattened", "Doctors call him very easy to post", "He was found under a giant bauble, very wide and very thin. The reindeer used him as a sledge until he popped back. He says he saw his whole life flash by, and most of it was chimneys."],
	"marbles": ["Santa Loses His Marbles", "Then finds them with his foot", "Forty-one marbles took part. \"We have been practising all year,\" said a blue one. Judges gave him a six for the landing and a nine for the noise he made on the way down."],
	"cushion": ["Santa Blames Cushion", "Cushion says it was Santa", "The sound was heard three streets away. \"That was the cushion,\" he said, eleven times, to people who had not asked. The cushion has hired a lawyer."],
	"hug": ["Man Hugged Against His Will", "He secretly liked it", "A sleeping child held on for well over a second. \"Let me go,\" he said, hugging back. He would like it known that he had something in his eye, and that it was glitter."],
	"hat": ["Snowman Steals Santa's Hat", "\"It suits me,\" says snowman", "\"My head is made of snow,\" said the thief. \"It is always cold.\" The hat was returned after a short and very slow chase. The snowman has been let off with a warning, and a scarf."],
	"syrup": ["Santa Licks Kitchen Floor", "\"Mmm. Floor,\" he tells reporters", "He was stuck for some time and made the best of it. \"Needs pancakes,\" he said, from the floor. The syrup is thought to have been there since Tuesday."],
	"none": ["Nothing Happened", "Reporter very disappointed", "Our reporter waited in a bush all night with a camera. Nobody fell over. Nobody was hit by a train. \"It was all very professional,\" she said, close to tears."],
}
const SMALL_ADS := ["LOST: one pair of red trousers. Ask for Santa.", "WEATHER: snow. Obviously.", "FOR SALE: boxing glove. Used a lot last night.", "WANTED: quieter floorboards."]
const OTHER_NEWS := [
	["Naughty list grows by one", "A toaster has been added. It is the first kitchen appliance to make the list since the blender of 1987."],
	["Reindeer deny everything", "Asked who ate the carrots, all nine looked at the ceiling. The ceiling could not be reached for comment."],
	["Snowman joins local choir", "\"He has a very cold voice,\" said the conductor. Rehearsals will be held outside until March."],
	["Elves ask for longer legs", "The request was turned down, but only because nobody could reach the form."],
]
