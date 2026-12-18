"""Island Stories 1: validate Markdown and build a data-only UE4SS mod."""
from __future__ import annotations

import argparse
import hashlib
import os
import re
import shutil
import sys
from dataclasses import dataclass, field
from pathlib import Path

# Name -> (native dialogue ID, team ID). None means membership isn't verified.
CAST = {
    "段履霜": (19703, 19703), "段朝晨": (19706, 19706),
    "宇文逸": (1, None), "燕未还": (12011, 12011),
    "李元兴": (7502, 7502), "步微月": (19830, 19830),
    "路达": (19851, None), "船夫": (17001, None),
    "孔亮": (10269, 10269), "栾琼": (10277, None),
    "商葶苧": (10309, 10309), "涤罪僧": (5513, 5513),
    "商人": (10225, None), "铁蛋": (10701, 10701),
    "陈麟熙": (10221, None),
    "旁白": (2, None),
}
# Interacting with a companion on the island uses a separate scene actor.
ISLAND = {
    "孔亮": 20006, "铁蛋": 20011, "李元兴": 20014, "燕未还": 20015,
    "涤罪僧": 20018, "商葶苧": 20022, "段履霜": 20023,
    "段朝晨": 20024, "步微月": 20026,
}
FIELDS = {"格式", "故事", "触发", "在队", "人物", "另需在队", "触发人", "分幕触发人"}
MOD = "IslandStories"


@dataclass
class Act:
    name: str
    line: int
    team: list[int] = field(default_factory=list)
    speakers: list[int] = field(default_factory=list)
    pages: list[tuple[int, str | Path]] = field(default_factory=list)


@dataclass
class Story:
    path: Path
    key: str = ""
    line: int = 1
    acts: list[Act] = field(default_factory=list)
    errors: list[str] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)

    def issue(self, line, message, act="", warning=False):
        dest = self.warnings if warning else self.errors
        label = "警告" if warning else "错误"
        dest.append(f"{self.path.name}:{line} {label} {act} {message}")

    def summary(self):
        result = [self.path.name]
        for act in self.acts:
            images = sum(i == 0 for i, _ in act.pages)
            result.append(f"  {act.name} · {len(act.pages)-images} 页文字 · {images} 张图")
        return "\n".join(result + self.errors + self.warnings)


def parse(path: Path) -> Story:
    """A deliberately small, strict subset of YAML and paragraph Markdown."""
    s = Story(path)
    try:
        lines = path.read_text(encoding="utf-8-sig").splitlines()
    except (OSError, UnicodeError) as e:
        s.issue(1, f"无法读取 UTF-8 文件。{e}")
        return s
    for n, line in enumerate(lines, 1):
        if re.search(r"[\x00-\x1f\x7f]", line):
            s.issue(n, "请去掉控制字符，缩进请用空格。")
    if not lines or lines[0].strip() != "---" or "---" not in lines[1:]:
        s.issue(1, "请在文件开头用两行 --- 包住配置。")
        return s
    end = lines.index("---", 1)
    fields, aliases, extra = {}, {}, {}
    overrides = {}
    sections = {"人物": aliases, "另需在队": extra, "分幕触发人": overrides}
    section = ""
    for n, line in enumerate(lines[1:end], 2):
        if not line.strip():
            continue
        k, sep, v = line.strip().partition(":")
        k, v = k.strip(), v.strip()
        if not k or not sep:
            s.issue(n, "配置应写成 名称: 值，使用半角冒号。")
            continue
        if line.startswith(" "):
            if section not in sections or not re.match(r"^  \S", line):
                s.issue(n, "请在人物、另需在队或分幕触发人下使用两个空格缩进。")
                continue
            dest = sections[section]
        else:
            section = k
            if k not in FIELDS:
                s.issue(n, f"未知配置“{k}”。")
                continue
            dest = fields
            if k in sections and v:
                s.issue(n, f"请把{k}的内容写到下一行，缩进两个空格。")
        if k in dest:
            s.issue(n, f"重复配置“{k}”。")
        dest[k] = (v, n)

    s.key, s.line = fields.get("故事", ("", 1))
    if not s.key:
        s.issue(s.line, "请填写唯一的故事标识。")
    for key, expected in (("格式", "1"), ("触发", "无名岛对话后")):
        value, n = fields.get(key, ("", 1))
        if value != expected:
            s.issue(n, f"请填写 {key}: {expected}")
    for alias, (name, n) in aliases.items():
        if alias in CAST or name not in CAST or name == "旁白":
            s.issue(n, f"别名“{alias}”与已有名称冲突或目标“{name}”无效。")

    def lookup(name, line, act="", member=False):
        real = aliases.get(name, (name,))[0]
        if real not in CAST:
            s.issue(line, f"未识别人物“{name}”，请核对姓名或人物别名。", act)
            return None
        value = CAST[real][int(member)]
        if value is None:
            s.issue(line, f"暂不支持检查“{name}”是否在队。", act)
        return value

    def team(value, line, act=""):
        ids = []
        if not re.fullmatch(r"\[[^\[\]]*\]", value):
            s.issue(line, "在队名单请写成 [甲, 乙] 或 []。", act)
        elif value[1:-1].strip():
            for name in re.split("[,，]", value[1:-1]):
                npc = lookup(name.strip(), line, act, True)
                if npc and npc not in ids:
                    ids.append(npc)
        return ids

    base = team(*fields.get("在队", ("[]", 1)))
    required = {k: team(v, n, k) for k, (v, n) in extra.items()}

    def triggers(value, line, act=""):
        if not re.fullmatch(r"\[[^\[\]]+\]", value):
            s.issue(line, "请填写至少一位岛上触发人，例如 触发人: [铁蛋]。", act)
            return []
        ids = []
        for name in re.split("[,，]", value[1:-1]):
            name = name.strip()
            actor = ISLAND.get(aliases.get(name, (name,))[0])
            if not actor:
                s.issue(line, f"未识别岛上触发人“{name}”，请核对姓名。", act)
            elif actor not in ids:
                ids.append(actor)
        return ids

    default = triggers(*fields.get("触发人", ("", 1)))
    per_act = {k: triggers(v, n, k) for k, (v, n) in overrides.items()}
    title, current, names = False, None, set()
    root = (path.resolve().parent.parent / "assets" / "image").resolve()
    i = end + 1
    while i < len(lines):
        n, text = i + 1, lines[i].strip()
        i += 1
        if not text:
            continue
        if text.startswith("#"):
            match = re.fullmatch(r"(#{1,3}) +(.+)", text)
            if not match:
                s.issue(n, "标题必须有名称，请在 # 后加空格。")
                continue
            level, name = match.groups()
            if level == "#":
                if title or current:
                    s.issue(n, "只保留一个作品标题，放在第一幕之前。")
                title = True
            elif level == "##":
                if name in names:
                    s.issue(n, "幕名重复，请用不同的名称。", name)
                names.add(name)
                current = Act(name, n, list(dict.fromkeys(base + required.get(name, []))))
                current.speakers = per_act.get(name, default)
                s.acts.append(current)
            elif not current:
                s.issue(n, "场景应放在 ## 幕名 之后。")
            continue
        if not current:
            s.issue(n, "正文前需要 ## 幕名。")
            continue
        act = current.name
        while i < len(lines) and lines[i].strip() and not lines[i].strip().startswith("#"):
            text += lines[i].strip()
            i += 1
        if "![" in text:
            m = re.fullmatch(r"!\[[^\]]*\]\(([^)]+)\)", text)
            if not m:
                s.issue(n, "图片须独立成段，请检查空行和括号。", act)
                continue
            rel = Path(m[1])
            image = (path.parent / rel).resolve()
            if rel.anchor or not image.is_relative_to(root) or image.suffix.lower() not in (".png", ".jpg", ".jpeg"):
                s.issue(n, "请使用 assets/image 内的 PNG 或 JPEG 相对路径。", act)
                continue
            if not image.is_file():
                s.issue(n, f"找不到图片 {rel}，将跳过。", act, True)
                continue
            with image.open("rb") as f:
                head = f.read(8)
            if not head.startswith((b"\x89PNG\r\n\x1a\n", b"\xff\xd8\xff")):
                s.issue(n, "图片文件头无效，请检查格式。", act)
                continue
            current.pages.append((0, image))
            continue
        npc = 2
        if text.startswith("【"):
            m = re.fullmatch(r"【([^【】]+)】(.+)", text)
            if not m or "【" in m[2]:
                s.issue(n, "请检查发言人、括号和台词，每句对白之间空一行。", act)
                continue
            npc = lookup(m[1].strip(), n, act)
            text = m[2].strip()
        elif "【" in text or "】" in text or text == "---":
            s.issue(n, "请检查发言标记和空行，分幕使用 ## 幕名。", act)
            continue
        if npc:
            current.pages.append((npc, text))
    if not title:
        s.issue(end+2, "缺少 # 作品标题。")
    if not s.acts:
        s.issue(end+2, "至少需要一幕，请写 ## 幕名。")
    for name in required.keys() - names:
        s.issue(extra[name][1], "另需在队引用了不存在的幕。", name)
    for name in overrides.keys() - names:
        s.issue(overrides[name][1], "分幕触发人引用了不存在的幕。", name)
    for a in s.acts:
        if not a.pages:
            s.issue(a.line, "没有可播放内容。", a.name)
    return s


def check(paths):
    stories = [parse(p) for p in paths]
    seen = {}
    for s in stories:
        if s.key in seen:
            for item in (seen[s.key], s):
                item.issue(item.line, f"故事标识“{s.key}”重复。")
        elif s.key:
            seen[s.key] = s
    return stories


def build(stories, output: Path):
    """Write data as UTF-8 records, never executable Lua. Publish index last."""
    if not stories or any(s.errors for s in stories):
        raise ValueError("请先修正剧本错误。")
    folder = output / MOD
    scripts = folder / "Scripts"
    scripts.mkdir(exist_ok=True, parents=True)
    records = ["island-v2"]
    for story in sorted(stories, key=lambda s: s.key):
        records.append("story\t" + story.key)
        for act in story.acts:
            records.append("\t".join(("act", act.name, ",".join(map(str, act.team)),
                                      ",".join(map(str, act.speakers)))))
            for speaker, content in act.pages:
                if not speaker:
                    data = content.read_bytes()
                    content = hashlib.sha256(data).hexdigest() + content.suffix.lower()
                    (folder / content).write_bytes(data)
                records.append(f"{speaker}\t{content}")
    for src in (Path(__file__).parent / MOD / "Scripts").glob("*.lua"):
        dst = scripts / src.name
        if src.resolve() != dst.resolve():
            shutil.copyfile(src, dst)
    tmp = folder / "stories.tmp"
    tmp.write_text("\n".join(records) + "\n", encoding="utf-8", newline="\n")
    os.replace(tmp, folder / "stories.tsv")
    return folder


def process(paths, output=None):
    files = []
    for path in paths:
        files.extend(sorted(path.glob("*.md")) if path.is_dir() else [path])
    if not files:
        return False, "请选择至少一份 Markdown 剧本。"
    try:
        stories = check(files)
        errors = sum(len(s.errors) for s in stories)
        warnings = sum(len(s.warnings) for s in stories)
        report = "\n\n".join(s.summary() for s in stories)
        report += f"\n\n{len(stories)} 个故事 · {errors} 个错误 · {warnings} 个警告"
        if not errors and output:
            report += f"\n已生成 {build(stories, output)}"
        return not errors, report
    except (OSError, ValueError, RuntimeError) as e:
        return False, f"无法处理文件，请检查路径与权限。\n{e}"


def gui():
    import tkinter as tk
    from tkinter import filedialog, messagebox, ttk
    from tkinter.scrolledtext import ScrolledText

    win = tk.Tk()
    win.title("无名岛 · 剧本检查")
    win.geometry("730x490")
    win.minsize(590, 380)
    win.configure(bg="#f6f4eb")
    font = ("Microsoft YaHei UI", 11)
    win.option_add("*Font", font)
    ttk.Style().configure("TButton", font=font, padding=(12, 6))
    tk.Label(win, text="无名岛  /  剧本检查", bg="#f6f4eb", fg="#175951",
             font=(font[0], 18, "bold")).pack(anchor="w", padx=22, pady=(20, 5))
    status = tk.Label(win, bg="#f6f4eb", fg="#4c574d",
                      text="选择一份或多份 Markdown 剧本。检查不会修改原稿。")
    status.pack(anchor="w", padx=22, pady=(0, 12))
    pane = ScrolledText(win, font=font, wrap="word", padx=14, pady=12, state="disabled",
                        bg="#ffffff", fg="#243833", relief="flat", spacing3=4)
    pane.pack(fill="both", expand=True, padx=22)
    bar = tk.Frame(win, bg="#f6f4eb")
    bar.pack(fill="x", padx=22, pady=17)
    paths = []

    def run(output=None):
        ok, report = process(paths, output)
        status.config(text="已生成游戏文件" if output and ok else
                      "检查通过，请核对警告" if ok else "请修正后重新检查",
                      fg="#175951" if ok else "#ad422a")
        pane.config(state="normal")
        pane.delete("1.0", "end")
        pane.insert("1.0", report)
        pane.config(state="disabled")
        export.config(state="normal" if ok else "disabled")

    def choose():
        files = filedialog.askopenfilenames(title="选择剧本", filetypes=[("Markdown", "*.md")])
        if files:
            paths[:] = map(Path, files)
            again.config(state="normal")
            run()

    def save():
        dest = filedialog.askdirectory(title="选择输出目录，将在其中生成 IslandStories 文件夹")
        if not dest:
            return
        if (Path(dest) / MOD).exists() and not messagebox.askyesno(
            "更新框架与剧本", "将用本次选择的全部故事替换现有列表，并更新框架脚本。保留进度。继续吗？"
        ):
            return
        run(Path(dest))

    ttk.Button(bar, text="选择剧本", command=choose).pack(side="left")
    again = ttk.Button(bar, text="重新检查", command=run, state="disabled")
    again.pack(side="left", padx=10)
    export = ttk.Button(bar, text="生成游戏文件", command=save, state="disabled")
    export.pack(side="right")
    win.mainloop()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("paths", nargs="*", type=Path, help="Markdown files or folders")
    parser.add_argument("--out", type=Path, help="build IslandStories in this directory")
    args = parser.parse_args()
    if args.paths:
        ok, report = process(args.paths, args.out)
        print(report)
        sys.exit(0 if ok else 1)
    elif args.out:
        parser.error("--out requires at least one input")
    else:
        gui()
