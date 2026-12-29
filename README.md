# One-Button Horror

Project files for tutorial 01 of the One Full Game series by Phaix on YouTube (https://www.youtube.com/@Phaix).

Build a complete one-button horror game like The Last Elevator in Godot 4: the doors open, somebody runs to your elevator, and you close the doors after the survivor is in and before the monster is.
The whole game is one loop with await, two doors that slide with a tween, runners that are one number on a line, floors written as short words, a monster in disguise that shows its red eyes just in time, and a difficulty of three lerpf calls.

You ride down from floor 12 to floor 1. At every stop the doors open on a dark corridor. A survivor who is past the line when you press is saved, and everybody else stays outside. If a monster gets in, the run is over. On the first floor you have 1.3 seconds between a survivor and the monster behind them, on the last one 0.7 seconds. A disguise looks like a survivor until it is 9 meters away, on the last floor 6 meters. The project stands on its own, you need no other tutorial.

## Steps

Every step of the video is its own folder in `steps/`, the exact state at the end of that
part. Open the project in Godot 4.8, then open `steps/<step>/main.tscn` and press F6 to run
that step. The project's main scene is the final step.

| Folder | Part of the video |
|---|---|
| `steps/step_00_start` | Starting point (the project the video starts from) |
| `steps/step_01_the_doors` | Step 1 - The doors |
| `steps/step_02_the_runner` | Step 2 - The runner |
| `steps/step_03_one_button` | Step 3 - One button |
| `steps/step_04_the_disguise` | Step 4 - The disguise |

## Controls

- Space, Enter, a click or a tap on the button closes the doors, once they are open.
- At the end of a run, the same button starts a new one.

## Tests

```sh
godot --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd
```

## Support

Support the channel: https://ko-fi.com/phaix or https://github.com/sponsors/schemann

## License

Code and scenes: MIT (see LICENSE).
The figure and its animations: Animated Characters Protagonists by Kenney (www.kenney.nl), CC0, see character/License.txt.
The sounds: RPG Audio (https://kenney.nl/assets/rpg-audio), Impact Sounds (https://kenney.nl/assets/impact-sounds) and Foley Sounds (part of https://kenney.itch.io/kenney-game-assets) by Kenney (www.kenney.nl), CC0, see sounds/CREDITS.md.
