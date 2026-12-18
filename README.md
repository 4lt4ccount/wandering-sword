# 无名岛剧情框架 · Island Stories

简体中文 · [English](README.en.md)

为《逸剑风云决》编写无名岛短篇的非官方玩家 Mod。作者用 Markdown 写旁白、对白和插图，指定哪些人物必须在队。一个故事可以分成多幕，每次从海图返回无名岛，最多播放一幕。

**当前为实验版。** 校验器可以独立运行。游戏端已在 Windows 版 v1.24.32 的测试副本中打开原生对白。插图显示、原生对话结束判断和连续多次登岛后的进度仍在验证。建议使用备份存档和独立游戏副本。

## 写第一篇故事

将下面的例子保存为 UTF-8 编码的 `stories/听潮.md`。也可以把原稿和 [AI 创作指引](AGENTS.md) 交给写作助手整理。游戏运行时无需 AI。

```markdown
---
格式: 1
故事: island-tide
触发: 登上无名岛
在队: [燕未还]
---

# 听潮

## 留记

潮水退去，石阶上多出一道白线。

【燕未还】明日再来，看看海水能涨到哪一级。

## 回看

昨日的白线已经没入水中。

【燕未还】好在我把鞋放在了上一级。
```

| 写法 | 游戏中的含义 |
| --- | --- |
| `故事` | 保存进度用的唯一标识。发布后保持不变。 |
| `在队: []` | 不限制队伍。填入多个人名时，所有人都必须在队。 |
| `## 幕名` | 下次符合条件的登岛播放下一幕。幕名唯一，已发布的幕保持原名和顺序。 |
| `### 场景名` | 同一幕内的场景标记。 |
| `【人物】台词` | 使用原生对白框。普通段落为旁白，段落之间空一行。 |
| `![潮水](../assets/image/tide.png)` | 独立一段，图片放在与 `stories/` 同级的 `assets/image/`。支持 PNG 和 JPEG。 |

当前支持的角色见 [storytool.py](storytool.py) 中的 `CAST`。可以发言的人物只有一部分支持在队判断。写了台词不会自动添加在队条件。

## 检查与生成

在 Windows 上安装 Python 3.10 或更新版本，确保包含 Tkinter，且可以运行 `python`。无需额外的 Python 包。

1. 双击 [StoryTool.cmd](StoryTool.cmd)，选择一份或多份剧本。
2. 按行号修正错误，点击“重新检查”。缺失的图片会产生警告并被跳过。
3. 点击“生成游戏文件”，选择一个空的输出目录。工具会在其中生成 `IslandStories/`，包含 Lua 脚本、剧情数据和引用的图片。每次生成请选齐所有要保留的故事。

也可以在仓库根目录运行命令。第一条只检查，第二条检查后生成。

```powershell
python -X utf8 storytool.py stories
python -X utf8 storytool.py stories --out build
```

## 在游戏中加载

1. 关闭游戏，准备好能运行 [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) 的 Windows 游戏副本。此仓库不包含游戏、UE4SS 或游戏资源。
2. 将**生成的** `IslandStories/` 复制到 `Wandering_Sword/Binaries/Win64/ue4ss/Mods/`。确认里面有 `Scripts/main.lua` 和 `stories.tsv`。更新时保留原有的 `read-*.tsv` 和 `profile.txt`。
3. 在该目录的 `mods.txt` 里单独添加一行 `IslandStories : 1`，保留其他 Mod 的配置。
4. 启动游戏，经海图登上无名岛。直接读取岛上的存档不会触发。若未播放，在 `ue4ss/UE4SS.log` 中查找 `[IslandStories]`。

进度保存在 Mod 目录内，默认所有存档共用 `read-default.tsv`。要为新周目单独记录，请在启动前创建 `profile.txt`，只写一行新的英文名，如 `run2`。可用英文字母、数字、下划线和连字符。停用时将配置改为 `IslandStories : 0`。

## 许可与作品归属

本框架采用 [PolyForm Noncommercial 1.0.0](LICENSE)。在许可允许的非商业用途下，可以使用、修改和分发框架。分发时请附上许可全文或[许可链接](https://polyformproject.org/licenses/noncommercial/1.0.0)，并保留下面的声明。

Required Notice: Copyright 2026 4lt4ccount

本项目由玩家独立制作，与游戏开发商和发行商无隶属关系。许可仅适用于本仓库的框架和文档，不授予游戏本体、原作资源或他人作品的权利。作者自行创作的剧本与插图保留各自的授权条件。生成目录含剧本和图片，公开前请检查内容与授权。
