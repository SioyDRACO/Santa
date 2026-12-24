# Bad Day to be Santa

Three presents, one house, and some very clever children. This is the first playable piece: one snowy street and one finished house.

![The fireside menu, the street, the kitchen and the newspaper](docs/pictures/4-fireside.jpg)

**Play:** open `project.godot` in Godot 4.8 and press F5. The first time takes longer, because Godot has to import the models, textures and sounds.

**How we got here:** [DECISIONS.md](docs/DECISIONS.md) has every choice and the reason for it, and [CONVERSATION.md](docs/CONVERSATION.md) has the whole conversation.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Move | A/D or arrow keys | Left stick |
| Jump | Space, W or Up | A |
| Throw a snowball, toy or present | Hold the left mouse button to aim, let go to throw | Right stick to aim, right trigger |
| Pick up, put down, switch off (hold for some) | E | X |
| Next present in the sack | Q or the mouse wheel | Shoulder buttons |
| Pause | Esc | Start |

## How an evening goes
1. A snowman steals Santa's hat. Knock it off him with snowballs, or land on his head.
2. Bounce off the penguin onto the roof and drop down the chimney. Mia's drawing shows most of the traps inside.
3. Three ho's put the house to sleep. Each kid has pinned up a drawing of what they want: take the right present out of the sack and put it down by their letter. A wrong one gets thrown back. The letters change every time.
4. Traps still work. Dodge them, set them off from a distance, or hold E and switch them off. Yarn sends the cat away, and a teddy keeps a sleepwalking kid busy.
5. The spell wears off and a giant bauble gives chase. Get back to the fireplace before the candle burns down.

Four cookies are four mistakes, and each failed try adds one more, up to six. Yellow and black stripes always mean a trap, each one has a sign, and most show a red "!" just before they go off. Get away and the paper prints your worst moment. Get caught and the kids keep the photo.

## Rough test: the sleepwalkers
A separate try at a better game, in one 3D living room. The game above is unchanged.

**Play:** open `scenes/sleepwalkers.tscn` and press F6, or start Godot with `--path . res://scenes/sleepwalkers.tscn`.

| | Keyboard and mouse |
|---|---|
| Walk | W A S D or arrow keys |
| Dive | Space |
| Throw snow, or whatever he is holding | Left mouse button |
| Take, put down, switch a trap off (hold) | E |
| Pause | Esc |

![The sleepwalker test](docs/pictures/10-sleepwalker-test.jpg)

The kids are asleep, but they sleepwalk straight at their own traps. Bump them, dive in front, or deal with the trap first. When Santa takes the hit he has to hold the scream in until he reaches the window. Put every present on a glowing ring and leave by the chimney. If a kid is hit, everybody wakes up. Each night adds a little more.

- `scripts/night/night.gd`: the rules and scenes. Where presents go and how hard each night is are at the top and in `begin()`.
- `scripts/night/parlour.gd`: the room. `saver.gd`: Santa. `walker.gd`: the kids. `snares.gd`: the four traps. `outside.gd`: the street he screams into. `night_hud.gd`: everything written on the screen.

## Where things are
- `scripts/core/houses.gd`: the house as data (rooms, furniture, traps, clock) and all the jokes. The easiest place to tune.
- `scripts/world/level.gd`: the order of events, controls, camera and scenes. `step()` is the whole game without pictures; `looks()` is everything you see.
- `scripts/world/hands.gd`: carrying, throwing, presents and everything E does.
- `scripts/world/traps.gd`: one small class per trap, and the hat thief.
- `scripts/world/santa.gd`: speed, jump and gravity are the constants at the top.
- `scripts/world/street.gd`, `house.gd`: light and colour outside and in.
- `scripts/ui/fireside.gd`: the menu by the fire. `hud.gd`: the nice list, cookie plate, candle and prompts. `menu.gd`: pause, options and results. `kit.gd`: lettering and colours.
- `art_source/`: Python that makes every model (Blender), texture and sound.

## Checks
Run with the Godot console program from this folder:
- `--headless res://tests/bot.tscn -- skill=0.6 runs=8` plays whole deliveries.
- `--headless res://tests/hands_test.tscn` tries every interaction.
- `res://tests/input_test.tscn -- menu` uses real key and mouse events. Other parts: `street`, `house`, `endings`, `keen`.
- `--headless res://tests/fall_probe.tscn` knocks Santa about 300 times to check he never drops through a floor.
- `res://tests/perf.tscn -- size=1920x1080` measures speed, and `res://tests/hitch_test.tscn` looks for stutters. Run each on its own.
- `res://tests/shots.tscn` and `res://tests/menu_shot.tscn` retake the pictures in `shots/`.

For the sleepwalkers:
- `--headless res://tests/night_bot.tscn -- middling 20 2` plays night 2 twenty times. Players: `careful`, `middling`, `clumsy`, `rusher`, `sniper`, `idle`.
- `res://tests/night_input.tscn` uses real key and mouse events, and `res://tests/night_perf.tscn` measures speed.
- `res://tests/night_shots.tscn`, `night_strips.tscn` and `night_film.tscn -- middling 1 1` take pictures.

Carols are public domain (Silent Night, Jingle Bells, Deck the Halls, We Wish You a Merry Christmas). The Fraunces and Caveat fonts are under the SIL Open Font License; their licences are in `assets/fonts/`.
