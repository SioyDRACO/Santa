# Bad Day to be Santa

You're Santa. The kids want to catch you, so they've built traps and baited them with cookies. Your spell puts them to sleep, but now they're sleepwalking, and they're hungry.

![The first house on the street, with Santa on the roof](docs/pictures/12-title.jpg)

**Play:** double-click `Play Bad Day to be Santa.cmd`. It needs Godot 4.8 and looks for it in your Downloads folder. Or open `project.godot` in Godot 4.8 and press F5. The first start takes longer, because Godot has to import the models, textures and sounds.

**How we got here:** [DECISIONS.md](docs/DECISIONS.md) has every choice and the reason for it, and [CONVERSATION.md](docs/CONVERSATION.md) has the whole conversation.

| | Keyboard | Mouse | Gamepad |
|---|---|---|---|
| Walk | W A S D or arrow keys | Hold the right button to walk to the pointer | Left stick |
| Take, put down | E | Left button | A |
| Dive, shake a kid off | Space | | B |
| Pause | Esc | | Start |
| Full screen | F11 | | |

## How a night goes
1. Carry the presents from the sack to the golden shapes under the tree, one at a time.
2. The kids sleepwalk towards the cookies on their own traps. Dots on the floor show where they're heading. Bump them to turn them around, or dive in and take the hit yourself.
3. When Santa gets hurt, he has to hold the scream in until he reaches the window. If he can't, everybody wakes up.
4. Kids who are awake want a hug, and the first one gets his hat. After that he has to shake free fast, or he loses his coat, and then he's caught. Bump the thief once they're asleep again to get his things back. If he's caught, he tries the same house again, a little easier each time.
5. When every present is under the tree, leave by the chimney.

![The scream, the boxing glove, a dive, a hug, the power cut and getting caught](docs/pictures/14-moments.jpg)

## The street
1. **Mia:** a very large mousetrap.
2. **Leo and Yuki:** a boxing glove in a gift box, and a teddy that keeps a kid busy.
3. **Nils:** a toy train that takes passengers, and marbles.
4. **Ada:** the power goes out.
5. **Grandma:** four sleepers, and she wants to dance.

After that the street goes on with the same houses shuffled: other wallpaper, other kids, and a little faster each time.

![The five houses and Grandma's living room](docs/pictures/13-five-houses.jpg)

## After a play test
The game writes one line per try to `%APPDATA%\Godot\app_userdata\Bad Day to be Santa\playtests.txt`: which house, how long it took, what went wrong and how smoothly it ran. Nothing is sent anywhere.

## Where things are
- `scripts/doll/homes.gd`: the five houses as data: who lives there, their traps, the furniture, and how fast the kids are. The easiest place to tune.
- `scripts/doll/evening.gd`: the rules, the controls and the log. `step()` is the whole game without pictures; `looks()` is everything you see.
- `scripts/doll/nick.gd`: Santa. `kiddo.gd`: the kids and Grandma. `snag.gd`: the traps.
- `scripts/doll/shots.gd`: the camera and the short scenes. `hints.gd`: the few words on the screen. `board.gd`: the pause sign.
- `scripts/doll/dollhouse.gd`: the room and its light. `village.gd`: the street, the front of the house and the yard under the window.
- `scripts/doll/toy.gd`, `toy.gdshader`: how painted wood looks.
- `art_source/`: Python that makes everything you see and hear. `toys_*.py` and `wood.py` make the wooden models in Blender, and `build_audio.py` makes the music and sounds.

## Checks
Run with the Godot console program from this folder:
- `--headless res://tests/evening_bot.tscn -- fair 3 20` plays house 3 twenty times. Players: `good`, `fair`, `new`.
- `res://tests/evening_whole.tscn -- 1 7` plays from the title through the ending, at five times the speed.
- `res://tests/evening_keys.tscn` uses real key, mouse and gamepad events.
- `res://tests/evening_speed.tscn` measures speed. Run it on its own.
- `res://tests/evening_film.tscn` takes pictures of any moment.

## The earlier game
The street with the hat-stealing snowman and Mia's house seen from the side is still here and still works. Open `scenes/main.tscn` and press F6.

![The fireside menu, the street, the kitchen and the newspaper](docs/pictures/4-fireside.jpg)

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Move | A/D or arrow keys | Left stick |
| Jump | Space, W or Up | A |
| Throw a snowball, toy or present | Hold the left mouse button to aim, let go to throw | Right stick to aim, right trigger |
| Pick up, put down, switch off (hold for some) | E | X |
| Next present in the sack | Q or the mouse wheel | Shoulder buttons |
| Pause | Esc | Start |

Its code is in `scripts/core`, `scripts/world` and `scripts/ui`, its models in `assets/models`, and its checks are `tests/bot.tscn`, `hands_test`, `input_test`, `fall_probe`, `perf`, `hitch_test`, `shots` and `menu_shot`.

Carols are public domain (Silent Night, Jingle Bells, Deck the Halls, We Wish You a Merry Christmas). The Fraunces and Caveat fonts are under the SIL Open Font License; their licences are in `assets/fonts/`.
