# 无名岛故事集 v0.1 · Island Stories

简体中文 · [English](README.en.md)

《逸剑风云决》的非官方玩家 Mod。登上无名岛后，主动找指定人物选择“交谈”才会播放短篇。条件满足时，第一句直接进入故事。每次登岛所有故事合计最多播放一幕，播完后再交谈恢复原本的日常对白。

[下载整合包（含 UE4SS）](https://github.com/4lt4ccount/wandering-sword/releases/download/v0.1/IslandStories-v0.1-Full.zip) · [已有 UE4SS，下载纯 Mod](https://github.com/4lt4ccount/wandering-sword/releases/download/v0.1/IslandStories-v0.1.zip) · [发布说明](https://github.com/4lt4ccount/wandering-sword/releases/tag/v0.1)

共三篇故事、十幕剧情、三张插图。Windows 玩家只需下载一个 ZIP，无需安装 Python 或运行安装脚本。

| 收录的剧本 | 在队要求 | 找谁交谈 |
| --- | --- | --- |
| [段氏兄妹](stories/段氏兄妹.md) · 烤鱼、拾花、甜汤 | 段朝晨和段履霜 | 第一幕只找燕未还，后两幕找兄妹任一人 |
| [孔亮](stories/孔亮.md) · 胭脂、过山、问路 | 孔亮 | 每一幕都找孔亮 |
| [铁蛋](stories/铁蛋.md) · 拜师、拳意、家书、太祖长拳 | 铁蛋 | 每一幕都找铁蛋 |

**实验版。** 已在 Windows 版 v1.24.32 的隔离副本中测试《段氏兄妹》和《孔亮》的六幕及三张插图。《铁蛋》四幕通过剧本与打包校验，未单独实机测试。测试使用真实角色交谈、辅助翻页和模拟再次登岛。框架只对与当前人物日常台词完全匹配的单页无选项对白做显示替换，隐藏并自动翻过原页。原页可能仍进入历史或被配音插件读取。Steam 原目录实测《烤鱼》时，配音插件也记录到了隐藏的问候。未验证实际语音播放和其他版本，建议备份存档。

## 在游戏中加载

1. 关闭游戏。在 Steam 游戏库中右键《逸剑风云决》，选择「管理 → 浏览本地文件」。看到 `JH.exe` 就到了游戏根目录。
2. **首次安装**，将 `IslandStories-v0.1-Full.zip` 里的 `Wandering_Sword` 文件夹解压到根目录，合并同名文件夹。**已经装过 UE4SS 或配音 Mod**，为避免覆盖加载器和配置，请改用纯 Mod 包，将其中的 `IslandStories/` 放进 `Wandering_Sword/Binaries/Win64/ue4ss/Mods/`。更新时保留 `read-*.tsv` 和 `profile.txt`。
3. 包内的 `enabled.txt` 会自动启用 Mod。若以前在 `mods.txt` 里写过 `IslandStories : 0`，请先移除该禁用项。无需改动其他 Mod。
4. 启动游戏，在无名岛选择对应人物的“交谈”。空白进度可以从岛上存档开始。已有已读记录时，需经海图重新登岛才能解锁下一次机会。直接读档不会推进进度。若未播放，在 `ue4ss/UE4SS.log` 中查找 `[IslandStories]`。

进度保存在 Mod 目录内，默认所有存档共用 `read-default.tsv`。要为新周目单独记录，请在启动前创建 `profile.txt`，只写一行新的英文名，如 `run2`。可用英文字母、数字、下划线和连字符。卸载时关闭游戏，将整个 `IslandStories` 文件夹移出 `Mods`。

整合包包含 [UE4SS 官方玩家版](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/experimental) `3.0.1-1018-g662df915` 的两个 DLL、引擎 4.26 配置及独立的 [MIT 许可](https://github.com/UE4SS-RE/RE-UE4SS/blob/662df915/LICENSE)。仅当加载器由本包安装且没有其他 Mod 使用时，卸载后可将 `Win64` 下的 `dwmapi.dll` 和 `ue4ss` 一并移出。

## 写第一篇故事

将下面的例子保存为 UTF-8 编码的 `stories/听潮.md`。也可以把原稿和 [AI 创作指引](AGENTS.md) 交给写作助手整理。游戏运行时无需 AI。

```markdown
---
格式: 1
故事: island-tide
触发: 无名岛对话后
触发人: [燕未还]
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
| `触发人: [段朝晨, 段履霜]` | 找任意一人交谈即可。必填。可选人物见下文。 |
| `分幕触发人` | 覆盖某一幕的触发人。另起一行缩进两个空格，写 `烤鱼: [燕未还]`。 |
| `在队: []` | 不限制队伍。填入多个人名时，所有人都必须在队。 |
| `## 幕名` | 下次符合条件的登岛播放下一幕。幕名唯一，已发布的幕保持原名和顺序。 |
| `### 场景名` | 同一幕内的场景标记。 |
| `【人物】台词` | 使用原生对白框。普通段落为旁白，段落之间空一行。 |
| `![潮水](../assets/image/tide.png)` | 独立一段，图片放在与 `stories/` 同级的 `assets/image/`。支持 PNG 和 JPEG。 |

支持的触发人有孔亮、铁蛋、李元兴、燕未还、涤罪僧、商葶苧、段履霜、段朝晨和步微月。对白与在队名单见 [storytool.py](storytool.py) 的 `CAST`。写了台词不会自动添加在队条件。旧版剧本需更新触发项、填写触发人并重新生成，脚本和数据请一起升级。

## 检查与生成

在 Windows 上安装 Python 3.10 或更新版本，确保包含 Tkinter，且可以运行 `python`。无需额外的 Python 包。

1. 双击 [StoryTool.cmd](StoryTool.cmd)，选择一份或多份剧本。
2. 按行号修正错误，点击“重新检查”。缺失的图片会产生警告并被跳过。
3. 点击“生成游戏文件”，选择一个空的输出目录。自制包请自行在生成的 IslandStories 目录里添加空白 enabled.txt。工具会在其中生成 `IslandStories/`，包含 Lua 脚本、剧情数据和引用的图片。每次生成请选齐所有要保留的故事。

也可以在仓库根目录运行命令。第一条只检查，第二条检查后生成。

```powershell
python -X utf8 storytool.py stories
python -X utf8 storytool.py stories --out build
```

## 许可与作品归属

本框架采用 [PolyForm Noncommercial 1.0.0](LICENSE)。在许可允许的非商业用途下，可以使用、修改和分发框架。分发时请附上许可全文或[许可链接](https://polyformproject.org/licenses/noncommercial/1.0.0)，并保留下面的声明。

Required Notice: Copyright 2026 4lt4ccount

本项目由玩家独立制作，与游戏开发商和发行商无隶属关系。上述非商业许可适用于本仓库的框架、文档及所附三篇剧本和三张插图中作者有权授权的部分，不授予游戏本体、原作资源或第三方作品的权利。其他作者自行创作的内容保留各自的授权条件。
