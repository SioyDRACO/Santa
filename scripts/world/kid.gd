class_name Kid
extends Node3D
## A kid who set the traps. Usually asleep, thanks to the spell.

const LOOKS := {
	"Mia": {hair = "HairA", hair_color = Color("6b3f22"), pajama = Color("e87f9a"), skin = Color("f2c1a0"), size = 1.0},
	"Leo": {hair = "HairC", hair_color = Color("2b2024"), pajama = Color("5fae7f"), skin = Color("b87a55"), size = 1.05},
	"Sam": {hair = "HairB", hair_color = Color("d98a3a"), pajama = Color("6f9fdc"), skin = Color("f6cfb4"), size = 0.84},
}
const HANG := 0.85  # modelled with arms held out sideways
var who := ""
var mood := "asleep"  # awake, run, asleep, sleepwalk, munch, smug, hug
var lie := "front"  # front, back, sit
var face := 1.0
var _parts := {}
var _puppet: Puppet
var _rest := {}
var _t := 0.0
var _drop := 1.0
var _z: Label3D

func setup(id: String) -> Kid:
	who = id
	return self

func _ready() -> void:
	var k: Dictionary = LOOKS[who]
	var m := Mats.model("kid", {"stripe__pajama": k.pajama, "hair__kid": k.hair_color, "fur__curls": k.hair_color, "kid_skin": k.skin, "kid_nose": (k.skin as Color).darkened(0.12)})
	add_child(m)
	scale = Vector3.ONE * float(k.size)
	_parts = Mats.parts(m)
	_puppet = Puppet.new(m)
	_parts.merge(_puppet.bones)
	for id: String in ["HairA", "HairB", "HairC"]:
		(_parts[id] as Node3D).visible = id == k.hair
	for id in ["EyeR", "EyeL", "ShutR", "ShutL", "Mouth", "HairA", "HairB", "HairC"]:
		(_parts[id] as Node3D).reparent(_parts.Head)
	for id in ["Head", "ArmR", "ArmL"]:
		(_parts[id] as Node3D).reparent(_parts.Body)
	for id in _parts:
		_rest[id] = (_parts[id] as Node3D).transform
	_t = randf() * 9.0
	_z = Label3D.new()
	_z.font = Kit.hand(700)
	_z.font_size = 100
	_z.pixel_size = 0.0032
	_z.text = "z"
	_z.modulate = Color("bcd6ff")
	_z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_z)

## Something to hold on to, so it does not have to be Santa.
func hug_teddy() -> void:
	var t := Mats.model("teddy")
	t.position = Vector3(0, 0.12, 0.3)
	t.scale = Vector3.ONE * 0.75
	(_parts.Body as Node3D).add_child(t)

func set_mood(m: String) -> void:
	if m == mood:
		return
	mood = m
	_drop = 0.0

func step(dt: float) -> void:
	_t += dt
	_drop = minf(1.0, _drop + dt * 2.6)
	var m: Node3D = get_child(0)
	for id in _rest:
		(_parts[id] as Node3D).transform = _rest[id]
	var shut := mood in ["asleep", "sleepwalk", "munch"]
	for id in ["EyeR", "EyeL"]:
		(_parts[id] as Node3D).visible = not shut
	for id in ["ShutR", "ShutL"]:
		(_parts[id] as Node3D).visible = shut
	var body: Node3D = _parts.Body
	var head: Node3D = _parts.Head
	var mouth: Node3D = _parts.Mouth
	mouth.scale = Vector3(0.7, 0.4, 1.0)
	m.transform = Transform3D.IDENTITY
	_z.visible = mood == "asleep" and _drop >= 1.0
	match mood:
		"asleep":
			var k := _bounce(_drop)
			var breath := sin(_t * 2.0)
			body.scale = Vector3.ONE * (1.0 + breath * 0.02)
			mouth.scale = Vector3(1.0, 0.75 + breath * 0.3, 1.0)
			match lie:
				"front":  # face down, mid-run
					m.basis = Basis(Vector3.UP, face * PI * 0.5) * Basis(Vector3.RIGHT, k * 1.42)
					m.position.y = 0.19 * k
					_arms(-2.8 * k, 0.25)
				"back":
					m.basis = Basis(Vector3.UP, face * PI * 0.5) * Basis(Vector3.RIGHT, -k * 1.5)
					m.position.y = 0.2 * k
					_arms(0.0, 1.0 * k)
				"sit":
					m.basis = Basis(Vector3.UP, face * 0.5)
					m.position.y = -0.17 * k
					_legs(-1.45 * k, -1.45 * k)
					head.rotation.x = 0.45 * k + breath * 0.05
					head.rotation.z = 0.25 * k
					_arms(0.0, 0.25)
			var age := fmod(_t * 0.5, 1.0)
			_z.position = Vector3(0.25 * sin(age * 5.0), 0.55 + age * 0.9 + (0.6 if lie == "sit" else 0.0), 0.35)
			_z.scale = Vector3.ONE * (0.5 + age)
			_z.transparency = age * age
		"awake":
			m.rotation.y = face * 0.6
			m.position.y = absf(sin(_t * 11.0)) * 0.16
			_arms(-2.7 + sin(_t * 18.0) * 0.3, 0.3)
			mouth.scale = Vector3(1.5, 1.6, 1.0)
		"run":
			m.rotation.y = face * 1.1
			m.position.y = absf(sin(_t * 15.0)) * 0.1
			_legs(sin(_t * 15.0), -sin(_t * 15.0))
			_arms(-1.5, 0.15)
			mouth.scale = Vector3(1.4, 1.4, 1.0)
		"sleepwalk":
			m.rotation.y = face * 1.15
			m.rotation.z = sin(_t * 3.4) * 0.09
			_legs(sin(_t * 6.8) * 0.5, -sin(_t * 6.8) * 0.5)
			_arms(-1.5, 0.0)
			head.rotation.z = sin(_t * 1.7) * 0.2
		"munch":  # eating a snowball without waking up
			m.rotation.y = face * 0.5
			_arms(-1.9 + sin(_t * 13.0) * 0.12, -0.5)
			mouth.scale = Vector3(1.2, 0.5 + 0.7 * absf(sin(_t * 13.0)), 1.0)
			head.rotation.x = -0.1 + sin(_t * 13.0) * 0.05
		"hug":
			m.rotation.y = face * 1.2
			_arms(-1.4, -0.35)
			mouth.scale = Vector3(1.6, 0.6, 1.0)
			head.rotation.x = -0.15
		"smug":
			m.rotation.y = face * 0.35
			m.position.y = absf(sin(_t * 9.0)) * 0.08
			_arms(-2.6 + sin(_t * 9.0) * 0.2, 0.25)
			mouth.scale = Vector3(1.5, 1.0, 1.0)
	_puppet.pull()

func _bounce(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0) * cos(x * 7.0) if x < 1.0 else 1.0

func _arms(raise: float, out: float) -> void:
	(_parts.ArmR as Node3D).rotation = Vector3(raise, 0, HANG - out)
	(_parts.ArmL as Node3D).rotation = Vector3(raise, 0, out - HANG)

func _legs(r: float, l: float) -> void:
	(_parts.LegR as Node3D).rotation.x = r
	(_parts.LegL as Node3D).rotation.x = l
