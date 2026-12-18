# Island Stories for Wandering Sword

[简体中文](README.md) · English

An unofficial fan mod for writing short stories set on Nameless Island in *Wandering Sword*. Write dialogue, narration and illustration cues in Markdown, then choose who must be in the party. Each trip from the sea map to the island can play at most one act.

**Experimental build.** The validator runs independently. Native dialogue has opened in a Windows test copy of game version 1.24.32. Illustration display, dialogue completion detection and progress across repeated trips still need end-to-end testing. Use a separate game copy and backed-up saves.

## Write a story

Save this example as UTF-8 in `stories/tide.md`. The parser expects the Chinese field names, trigger and character names shown here. Dialogue and narration can be written in English. You can also give an assistant your draft and the [authoring guide](AGENTS.md). The game needs no AI service.

```markdown
---
格式: 1
故事: island-tide
触发: 登上无名岛
在队: [燕未还]
---

# High Tide

## A mark on the steps

The ebbing tide leaves a white line on the stone.

【燕未还】Let's see how far the water climbs tomorrow.

## One step higher

Yesterday's line is underwater.

【燕未还】Good thing I left my shoes one step higher.
```

The two README examples are translations of one story. Use one at a time.

| Syntax | Meaning |
| --- | --- |
| `故事` | Unique progress key. Keep it stable after publication. |
| `在队: []` | No party requirement. If names are listed, all must be present. |
| `## Act name` | One act per eligible arrival. Keep published act names unique and in order. |
| `### Scene name` | A marker within the same act. |
| `【Name】Dialogue` | Native dialogue. Plain paragraphs are narration. Separate pages with a blank line. |
| `![Tide](../assets/image/tide.png)` | Put the image cue in its own paragraph. Store PNG or JPEG files under `assets/image/` next to the `stories/` directory. |

See `CAST` in [storytool.py](storytool.py) for supported names. Only some speakers support party checks. Giving a character a line does not add a party requirement.

## Check and build

On Windows, install Python 3.10 or later with Tkinter and make sure the `python` command works. No additional Python packages are required.

1. Double-click [StoryTool.cmd](StoryTool.cmd) and select one or more scripts.
2. Fix errors using the reported line numbers and click **重新检查** to check again. Missing pictures produce a warning and are skipped.
3. Click **生成游戏文件** and select an empty output directory. The tool creates `IslandStories/` with the Lua scripts, story data and referenced pictures. Include every story you want to keep each time you build.

From the repository root, the first command checks stories and the second also builds the mod.

```powershell
python -X utf8 storytool.py stories
python -X utf8 storytool.py stories --out build
```

## Load the mod

1. Close the game. Use a Windows copy of the game with [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) already working. The game, UE4SS and game assets are distributed separately.
2. Copy the **generated** `IslandStories/` folder into `Wandering_Sword/Binaries/Win64/ue4ss/Mods/`. Check for `Scripts/main.lua` and `stories.tsv` inside the mod folder. Keep existing `read-*.tsv` and `profile.txt` files when updating.
3. Add `IslandStories : 1` on its own line in `Mods/mods.txt`. Leave other entries intact.
4. Launch the game and travel to the island from the sea map. Loading an island save directly does not trigger a story. For diagnostics, search `ue4ss/UE4SS.log` for `[IslandStories]`.

All saves use the same `read-default.tsv` in the mod folder by default. For a separate playthrough, create `profile.txt` there before launching and enter a new one-line name such as `run2`. Use ASCII letters, digits, underscores or hyphens. Set `IslandStories : 0` to disable the mod.

## License and ownership

The framework uses [PolyForm Noncommercial 1.0.0](LICENSE). You may use, modify and redistribute it for noncommercial purposes under the license. Include the license text or [its URL](https://polyformproject.org/licenses/noncommercial/1.0.0) and retain the following notice when redistributing.

Required Notice: Copyright 2026 4lt4ccount

This independent fan project is unaffiliated with the game's developer and publisher. The license covers the framework and documentation in this repository. It grants no rights to the game, its assets or other people's work. Authors retain their own licensing terms for original stories and artwork. Generated folders contain story text and images, so review them before sharing.
