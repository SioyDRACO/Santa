# Decisions

What was chosen for *Bad Day to be Santa*, who chose it and why, and what was turned down. It all happened on 24 December 2026. The full record is in [CONVERSATION.md](CONVERSATION.md).

## Where things stand

- **The game:** one snowy street and one finished house, playable from the menu to both endings. This is version 4.
- **The worry:** it plays like a short obstacle run with chores added. The play gets fixed before the models do.
- **On trial now:** the sleepwalkers, a separate rough test in one 3D living room. Only bots have played it so far.
- **How it's judged:** SioyDRACO and three testers play it with no explanation. If nobody laughs or starts again on their own, the idea is dropped, and the wobbling tower of presents is next in line.
- **On hold until then:** more houses, random layouts, new areas and better models.

## What the game has to be

Mostly in SioyDRACO's own words:

- **Who it's for:** "attract players immediately even if they are not used to games".
- **The feeling:** "People need to smile and laugh while playing it".
- **The play:** more to do than jump. Interaction is "the most important part".
- **The look:** a "Cozy feeling", and detailed. "I dont want everything to look like its make with clay".
- **The menus:** Santa's fireside, "but keep it professional like a AAA game".
- **The traps:** easy to recognise, with room between them.
- **The platform:** PC, so keyboard and mouse come first.

## Every decision, in order

| When | Decision | Who | Why | Now |
|---|---|---|---|---|
| 12:15 | Build in Godot 4.8 | SioyDRACO | Asked for it in the first message | Stands |
| 12:15 | Make the models in Blender | SioyDRACO | Picked over shapes made inside Godot, and over 2D | Stands. The scripts that make them are in `art_source/` |
| 13:01 | Scrap the alien museum game | SioyDRACO | Three testers didn't understand it, even after an explanation | Final |
| 13:26 | Make a Santa game: kids try to catch him, each area is a stage, every run is different, and being caught ends it | SioyDRACO | Own idea, after turning down four from Claude | Stands. Only one house exists so far |
| 13:31 | A spell puts everyone to sleep, but the traps still work. Sneaking is optional | SioyDRACO | To make people laugh | Stands |
| 13:38 | Call it *Bad Day to be Santa* | SioyDRACO | Already had the name | Stands |
| 13:38 | Set it in a neighbourhood with a playable street | SioyDRACO | To show the decorations and the snow | Stands. The 3D test has no playable street |
| 13:40 | Finish one house before building the rest | Claude's plan | To find out if it's funny before making more | Stands |
| 13:40 | Show the game from the side | Claude's default | Falls are easier to read from the side | Questioned at 18:48. The test is in full 3D instead |
| 14:13 | Harder, funnier, cosier and better looking, before anything new | SioyDRACO | First reaction to version 1 | Done in version 2 |
| 15:27 | Easier, wider, clearer traps and new characters | SioyDRACO | Version 2 was "too hard" and "very very cramped" | Done in version 3 |
| 15:39 | Menus with more depth, like a premium game | SioyDRACO | The menus "can also be better" | Claude's first try was rejected at 16:13 |
| 16:13 | No stars at the end of a level | SioyDRACO | It's a PC game and doesn't need them | Done in version 4 |
| 16:13 | The snowman steals Santa's hat instead of throwing snowballs | SioyDRACO | The old snowman was "just annoying" | Done in version 4 |
| 16:13 | The player puts the presents down by hand | SioyDRACO | "the game feels like its playing itself" | Done in version 4 |
| 16:17 | Fireside menus | SioyDRACO | Picked from three looks | Done in version 4 |
| 16:17 | Four new actions: throw snowballs, match each present to its kid, switch traps off, use things in the house | SioyDRACO | Picked all four on offer | Done in version 4, but the review found that most of them don't matter yet |
| 16:17 | Fraunces and Caveat as the fonts | SioyDRACO | The bubbly lettering looked cheap | Done in version 4 |
| 16:27 | Real materials instead of a clay look | SioyDRACO | Everything looked made of clay | Done in version 4 |
| 18:34 | Fix the play before the models | SioyDRACO | Worried that nobody would want to start again | Stands |
| 18:42 | See two more ideas before trying the wobbling tower | SioyDRACO | Picked from three next steps | Done |
| 18:49 | Try full 3D | SioyDRACO | It could be "more fun and interactive" | In the test. Claude doubted it at first, then changed its mind |
| 19:00 | Test the sleepwalkers in 3D: one living room, two kids, four traps, no new models | SioyDRACO | Picked from four possible tests | Built, waiting for players |
| 19:52 | Keep the project and this record on GitHub | SioyDRACO | To save the progress so far | Done |

## The versions

| Version | What was new | What SioyDRACO said next |
|---|---|---|
| [1](pictures/1-first-house.jpg), 14:12 | The street, Mia's house, five traps and the escape | "Make it harder and Funnier, The UI and Look need work" |
| [2](pictures/2-harder-and-funnier.jpg), 14:40 | Five more traps, a shorter escape, the newspaper, warmer rooms | "Now its too hard the traps are barely recognizable" |
| [3](pictures/3-snow-capped-menus.jpg), 16:06 | A wider house, marked traps, new characters, snow-capped menus and stars | "probably the worst UI I have ever seen" |
| [4](pictures/4-fireside.jpg), 18:03 | Fireside menus, presents placed by hand, the hat thief, real materials, a night street | "a lot of models still need work" |
| [3D test](pictures/10-sleepwalker-test.jpg), 19:50 | Sleepwalking kids in one 3D living room | Nobody has played it yet |

This repository starts with version 4 and the 3D test. The code for versions 1 to 3 was replaced along the way, so only the pictures are left.

## Turned down or set aside

| Idea | In short | What happened |
|---|---|---|
| *Humans Were Like This* | Aliens run a museum, and you invent what human objects were for | Built as a demo, then scrapped. It isn't in this repository |
| A simpler version of it | Pick one of three silly answers, with no puzzle | Turned down with the rest of that idea |
| Big Sneeze | Hold, aim and sneeze a room to pieces | Turned down |
| Shhh | Tiptoe past a sleeping dog with a stack of dishes | Turned down |
| Snowball | Roll a growing snowball through a town | Turned down |
| Hide in the crowd | Act like a robot so the hunter doesn't spot you | Turned down |
| [Wobbling tower](pictures/6-idea-wobbling-tower.jpg) | Carry as many presents as you dare | Set aside. Next in line if the sleepwalkers fail |
| [Big belly, big laugh](pictures/8-idea-big-belly.jpg) | Cookies inflate Santa, and laughing fires him across the room | Set aside |
| Storybook menus | Pages of an old picture book | The fireside won |
| Quiet menus | Soft lettering and no props | The fireside won |
| *Ho Ho Oh No!* and *Bonk the Halls* | Claude's names for the game | The first was taken, and SioyDRACO's name replaced the second |

## Planned, but not built

The whole plan is in [part 3 of the conversation](CONVERSATION.md#3-the-santa-idea-and-the-plan). If the play holds up, these come next:

- **Runs:** five stages of three houses, with random rooms, kids and traps. Each stage keeps the same difficulty.
- **Areas:** snowy village, city flats, beach bungalows, treehouses and a mountain lodge.
- **Traps:** ten more from the first list of 18: dart soldiers, giant fan, trampoline, ball cannon, skateboard, pillow cannon, swinging anchor, net, tinsel snare and wind-up nutcracker.
- **Gifts:** pick one of three after each house.
- **The ending:** one girl in earmuffs missed the spell. The kids only wanted to catch Santa to give him a present.
- **Extras:** outfits, a photo album, saving, and a house code for playing the same run as a friend.

## Never confirmed

Claude settled these by suggestion or by guessing. SioyDRACO hasn't said yes or no to any of them:

1. "not realistic low poly" was read as neither realistic nor low poly.
2. "Space grammar" was read as believable sizes, with furniture placed the way a family would use it.
3. Santa has several cookies (lives) in the street game, instead of being caught on the first hit.
4. The escape has a time limit.
5. The game is solo and offline. Playing together online would be a separate project later.
6. In the 3D test, the camera looks down from above and moves by itself, and being caught sends you back to night 1.

## Known weak spots

From the [review at 18:13](CONVERSATION.md#8-an-honest-review), kept for when it's the models' turn:

- **Too simple:** the deer, sleigh, train, car and nutcracker.
- **Badly placed:** almost all the furniture lines the back wall, the kitchen table has no chairs, the car has no road, and nothing ties the deer to the sleigh.
- **Wrong size:** the toaster is wider than the fridge.
- **Plain mistakes:** Sam's head goes through his headboard, one deer stands in a lamppost, and the same painting hangs in the house five times.
- **Play:** in the street game, traps can't set each other off or hit the kids.

## How we work

1. **One piece at a time.** Build it, play it, write notes, fix it. Then move on.
2. **Testers get no explanation.** If it needs one, the game is the problem.
3. **Play first, then models.**
4. **Bots only check** that the game can be finished and how hard it is. They can't tell whether it's fun.
5. **Downloads need a yes** from SioyDRACO first.
