# Island Stories v0.1 for Wandering Sword

[简体中文](README.md) · English

An unofficial fan mod for *Wandering Sword*. Talk to a designated character on Nameless Island to start a story in place of their usual greeting. All stories share a limit of one act per visit. Talking again after the act restores the usual greeting.

[Full ZIP with UE4SS](https://github.com/4lt4ccount/wandering-sword/releases/download/v0.1/IslandStories-v0.1-Full.zip) · [Mod only for existing UE4SS installations](https://github.com/4lt4ccount/wandering-sword/releases/download/v0.1/IslandStories-v0.1.zip) · [Release notes](https://github.com/4lt4ccount/wandering-sword/releases/tag/v0.1)

Three stories, ten acts and three illustrations in Simplified Chinese. Windows players need just one ZIP. No Python or installer is required.

| Story | Party requirement | Conversation target |
| --- | --- | --- |
| [The Duan siblings](stories/段氏兄妹.md) | Both siblings | Talk to 燕未还 for act one and either 段朝晨 or 段履霜 for acts two and three |
| [Kong Liang](stories/孔亮.md) | 孔亮 | Talk to 孔亮 for each of three acts |
| [Tie Dan](stories/铁蛋.md) | 铁蛋 | Talk to 铁蛋 for each of four acts |

**Experimental build.** The four Tie Dan acts were checked during packaging and have yet to be tested in-game. The six Duan and Kong Liang acts and three illustrations were tested in an isolated Windows v1.24.32 copy with native conversations, accelerated page turns and simulated return visits. The mod hides and advances a single page only if it has no choices and exactly matches the current actor's idle line. The original page may still appear in dialogue history or reach voice plugins. The Steam build played 烤鱼 with the voice mod's dialogue bridge loaded. The bridge also recorded the hidden greeting. Voice playback and other configurations remain untested. Back up your saves.

## Load the mod

1. Close the game. In the Steam library, right-click Wandering Sword and select Manage → Browse local files. The game root contains `JH.exe`.
2. **First install** — extract the `Wandering_Sword` folder from `IslandStories-v0.1-Full.zip` into the game root and merge the folders. **Already using UE4SS or a voice mod?** Use the mod-only ZIP to preserve your loader and settings. Copy its `IslandStories/` folder into `Wandering_Sword/Binaries/Win64/ue4ss/Mods/`. Keep existing `read-*.tsv` and `profile.txt` files when updating.
3. The included `enabled.txt` activates the mod. Remove any previous `IslandStories : 0` override from `Mods/mods.txt`. Leave other mods intact.
4. Start the game and speak to a target on the island. A fresh profile can start from an island save. Once progress exists, travel back from the sea map to unlock another act. Reloading alone never advances the story. For diagnostics, search `ue4ss/UE4SS.log` for `[IslandStories]`.

All saves use the same `read-default.tsv` in the mod folder by default. For a separate playthrough, create `profile.txt` there before launching and enter a new one-line name such as `run2`. Use ASCII letters, digits, underscores or hyphens. To uninstall, close the game and move the entire `IslandStories` folder out of `Mods`.

The full ZIP includes two DLLs from the [official UE4SS build](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/experimental) `3.0.1-1018-g662df915`, settings for Unreal Engine 4.26 and its separate [MIT license](https://github.com/UE4SS-RE/RE-UE4SS/blob/662df915/LICENSE). Only remove `Win64/dwmapi.dll` and the `Win64/ue4ss` folder if this bundle installed them and no other mod uses them.

## Write a story

Save this example as UTF-8 in `stories/tide.md`. The parser expects the Chinese field names, trigger and character names shown here. Dialogue and narration can be written in English. You can also give an assistant your draft and the [authoring guide](AGENTS.md). The game needs no AI service.

```markdown
---
格式: 1
故事: island-tide
触发: 无名岛对话后
触发人: [燕未还]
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
| `触发人: [段朝晨, 段履霜]` | Talk to any one of these characters. At least one target is required. |
| `分幕触发人` | Override the targets for one act. Indent the next line by two spaces and write e.g. `A mark on the steps: [燕未还]`. |
| `在队: []` | No party requirement. If names are listed, all must be present. |
| `## Act name` | One act per eligible arrival. Keep published act names unique and in order. |
| `### Scene name` | A marker within the same act. |
| `【Name】Dialogue` | Native dialogue. Plain paragraphs are narration. Separate pages with a blank line. |
| `![Tide](../assets/image/tide.png)` | Put the image cue in its own paragraph. Store PNG or JPEG files under `assets/image/` next to the `stories/` directory. |

See `ISLAND` in [storytool.py](storytool.py) for conversation targets and `CAST` for speakers and party checks. Giving a character a line does not add a party requirement. To upgrade an older story, update its trigger, specify targets and rebuild. Install scripts and generated data together.

## Check and build

On Windows, install Python 3.10 or later with Tkinter and make sure the `python` command works. No additional Python packages are required.

1. Double-click [StoryTool.cmd](StoryTool.cmd) and select one or more scripts.
2. Fix errors using the reported line numbers and click **重新检查** to check again. Missing pictures produce a warning and are skipped.
3. Click **生成游戏文件** and select an empty output directory. For a custom build, add an empty enabled.txt in the generated IslandStories folder. The tool creates `IslandStories/` with the Lua scripts, story data and referenced pictures. Include every story you want to keep each time you build.

From the repository root, the first command checks stories and the second also builds the mod.

```powershell
python -X utf8 storytool.py stories
python -X utf8 storytool.py stories --out build
```

## License and ownership

The framework uses [PolyForm Noncommercial 1.0.0](LICENSE). You may use, modify and redistribute it for noncommercial purposes under the license. Include the license text or [its URL](https://polyformproject.org/licenses/noncommercial/1.0.0) and retain the following notice when redistributing.

Required Notice: Copyright 2026 4lt4ccount

This independent fan project is unaffiliated with the game's developer and publisher. The noncommercial license covers the framework, documentation and the author's licensable contributions to the three bundled stories and three illustrations. It grants no rights to the game, its assets or third-party work. Other authors retain their own licensing terms.
