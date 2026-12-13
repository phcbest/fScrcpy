#!/usr/bin/env python3
"""Generates structured, open-source-grade GitHub Release notes for fScrcpy.

Combines:
1. Human-curated highlights extracted from `CHANGELOG.md` (with automatic
   Conventional Commit grouping fallback if the version section is absent).
2. A standardized multi-architecture Download Guide table (Windows x64/ARM64
   Setup & Portable ZIP, macOS Apple Silicon/Intel DMG, Linux x64 DEB & Portable
   TAR.GZ) plus embedded scrcpy version, Portable Mode tip, macOS Gatekeeper tip,
   Linux install tip, and SHA-256 verification.
3. A collapsible categorized commit log and GitHub compare link.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path


def run_git(repo_root: Path, *args: str) -> str:
    try:
        res = subprocess.run(
            ["git", *args],
            cwd=str(repo_root),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
        )
        return res.stdout.strip() if res.returncode == 0 else ""
    except Exception:
        return ""


def read_locked_scrcpy_version(repo_root: Path) -> str:
    lock_path = repo_root / "third_party" / "scrcpy" / "runtime-lock.json"
    if not lock_path.exists():
        return "5.1"
    try:
        data = json.loads(lock_path.read_text(encoding="utf-8-sig"))
        return str(data.get("version", "5.1")).strip()
    except Exception:
        return "5.1"


def extract_changelog_section(changelog_path: Path, version: str) -> str | None:
    if not changelog_path.exists():
        return None
    text = changelog_path.read_text(encoding="utf-8-sig")
    # Match `## [1.0.0-beta.1]` or `## [v1.0.0-beta.1]` optionally followed by date.
    escaped = re.escape(version.lstrip("v"))
    header_re = re.compile(
        rf"^##\s+\[?v?{escaped}\]?(?:\s+-\s+.*)?\s*$",
        re.MULTILINE,
    )
    match = header_re.search(text)
    if not match:
        return None

    start = match.end()
    next_header = re.search(r"^##\s+", text[start:], re.MULTILINE)
    body = text[start : start + next_header.start()] if next_header else text[start:]
    cleaned = body.strip()
    return cleaned if cleaned else None


def find_previous_tag(repo_root: Path, current_tag: str) -> str | None:
    if not current_tag:
        return None
    prev = run_git(repo_root, "describe", "--tags", "--abbrev=0", f"{current_tag}^")
    return prev or None


def collect_commits(repo_root: Path, current_tag: str, prev_tag: str | None) -> list[tuple[str, str]]:
    rev_range = f"{prev_tag}..{current_tag}" if prev_tag else (current_tag or "HEAD")
    raw = run_git(repo_root, "log", rev_range, "--no-merges", "--pretty=format:%h%x09%s")
    if not raw:
        raw = run_git(repo_root, "log", "-n", "40", "--no-merges", "--pretty=format:%h%x09%s")
    commits: list[tuple[str, str]] = []
    for line in raw.splitlines():
        if "\t" not in line:
            continue
        sha, subject = line.split("\t", 1)
        commits.append((sha.strip(), subject.strip()))
    return commits


def categorize_commits(commits: list[tuple[str, str]]) -> dict[str, list[str]]:
    buckets: dict[str, list[str]] = {
        "✨ Features": [],
        "🐛 Bug Fixes": [],
        "⚡ Improvements & Refactor": [],
        "📦 CI, Build & Packaging": [],
        "📚 Docs & Tests": [],
        "🔧 Other": [],
    }
    cc_re = re.compile(r"^([a-zA-Z]+)(?:\(([^)]+)\))?(!)?:\s*(.+)$")
    for sha, subject in commits:
        m = cc_re.match(subject)
        if m:
            ctype = m.group(1).lower()
            scope = m.group(2)
            desc = m.group(4)
            formatted = f"- **{scope}**: {desc} (`{sha}`)" if scope else f"- {desc} (`{sha}`)"
            if ctype == "feat":
                buckets["✨ Features"].append(formatted)
            elif ctype == "fix":
                buckets["🐛 Bug Fixes"].append(formatted)
            elif ctype in ("perf", "refactor", "style"):
                buckets["⚡ Improvements & Refactor"].append(formatted)
            elif ctype in ("ci", "build"):
                buckets["📦 CI, Build & Packaging"].append(formatted)
            elif ctype in ("docs", "test"):
                buckets["📚 Docs & Tests"].append(formatted)
            else:
                buckets["🔧 Other"].append(formatted)
        else:
            buckets["🔧 Other"].append(f"- {subject} (`{sha}`)")
    return {k: v for k, v in buckets.items() if v}


def build_release_notes(
    repo_root: Path,
    version: str,
    tag: str,
    repo: str,
    prev_tag: str | None,
) -> str:
    clean_ver = version.lstrip("v")
    display_tag = tag or f"v{clean_ver}"
    scrcpy_ver = read_locked_scrcpy_version(repo_root)
    is_prerelease = "-" in clean_ver

    changelog_body = extract_changelog_section(repo_root / "CHANGELOG.md", clean_ver)
    commits = collect_commits(repo_root, tag, prev_tag)
    categorized = categorize_commits(commits)

    lines: list[str] = []

    if is_prerelease:
        lines.extend(
            [
                "> [!NOTE]",
                f"> **Pre-release (`{display_tag}`)**: This is a preview build for testing new features and packaging. Feedback & bug reports are welcome in [Issues](https://github.com/{repo}/issues).",
                f"> **测试预览版（`{display_tag}`）**：用于验证新特性与多架构打包流程，欢迎在 Issues 中反馈体验问题。",
                "",
            ]
        )

    # 1. Curated highlights from CHANGELOG.md (or auto-promoted feat/fix fallback)
    if changelog_body:
        lines.append(changelog_body)
        lines.append("")
    else:
        lines.append("## What's Changed / 本次更新")
        lines.append("")
        promoted = False
        for key in ("✨ Features", "🐛 Bug Fixes", "⚡ Improvements & Refactor"):
            items = categorized.get(key)
            if items:
                promoted = True
                lines.append(f"### {key}")
                lines.extend(items)
                lines.append("")
        if not promoted:
            lines.append("- Maintenance and stability improvements.")
            lines.append("")

    # 2. Standardized Multi-Arch Download Guide
    lines.extend(
        [
            "---",
            "",
            "## 📦 Download Guide / 安装包选型指南",
            "",
            f"All packages bundle the verified official **`scrcpy v{scrcpy_ver}`** + **`adb`** runtime out of the box (online hot-update & rollback supported in Settings Center).",
            f"所有安装包均已内置通过 SHA-256 校验的官方 **`scrcpy v{scrcpy_ver}` + `adb`** 运行时，开箱即用（亦可在设置中心在线热升级或回滚）。",
            "",
            "| Platform / 平台 | Architecture / 架构 | Package / 文件 | Recommendation / 说明 |",
            "| :--- | :--- | :--- | :--- |",
            f"| **Windows** | x64 (Intel / AMD) | `fScrcpy-v{clean_ver}-windows-x64-setup.exe` | Standard installer with Start Menu & Desktop shortcut / 常规安装版（推荐） |",
            f"| **Windows** | x64 (Intel / AMD) | `fScrcpy-v{clean_ver}-windows-x64-portable.zip` | True Portable (`portable.flag` → `portable_data/`, zero AppData writes) / 免安装绿色便携版 |",
            f"| **Windows (WoA)** | ARM64 (Snapdragon / Surface) | `fScrcpy-v{clean_ver}-windows-arm64-setup.exe` | Native Windows ARM64 installer / 原生 WoA 安装版 |",
            f"| **Windows (WoA)** | ARM64 (Snapdragon / Surface) | `fScrcpy-v{clean_ver}-windows-arm64-portable.zip` | Native Windows ARM64 portable archive / 原生 WoA 便携版 |",
            f"| **macOS** | Apple Silicon (M1–M4) | `fScrcpy-v{clean_ver}-macos-arm64.dmg` | Native `arm64` `.app` + `scrcpy-aarch64` / Apple Silicon 原生镜像 |",
            f"| **macOS** | Intel (x86_64) | `fScrcpy-v{clean_ver}-macos-x64.dmg` | Native `x86_64` `.app` + `scrcpy-x86_64` / Intel Mac 原生镜像 |",
            f"| **Linux** | x64 (x86_64) | `fScrcpy-v{clean_ver}-linux-x64.deb` | Debian / Ubuntu / Mint native installer (`/opt/fscrcpy`) / Debian 系安装版 |",
            f"| **Linux** | x64 (x86_64) | `fScrcpy-v{clean_ver}-linux-x64-portable.tar.gz` | Universal portable bundle for any distro (`portable.flag`) / 全发行版通用便携包 |",
            "| **Checksums** | All | `SHA256SUMS.txt` | SHA-256 integrity hashes for all release files / 全量安装包校验值 |",
            "",
            "### 💡 First-Launch Tips / 首次使用提示",
            "",
            "- **macOS Gatekeeper**: Since this open-source build is ad-hoc signed (not Apple-notarized), if macOS warns that `fScrcpy.app` is damaged or from an unidentified developer, drag it to `/Applications` and run once in Terminal:",
            "  ```bash",
            "  xattr -cr /Applications/fScrcpy.app",
            "  ```",
            "- **Windows Portable Mode / 便携模式**: Keep `portable.flag` beside `fscrcpy.exe` to store all configs and hot-updated runtimes in `./portable_data/`. Delete `portable.flag` to switch back to `%APPDATA%`.",
            f"- **Linux Quick Install / Linux 安装提示**: On Ubuntu / Debian / Mint, run `sudo apt install ./fScrcpy-v{clean_ver}-linux-x64.deb`; on Arch / Fedora or other distros, extract `fScrcpy-v{clean_ver}-linux-x64-portable.tar.gz` and launch `./fscrcpy`.",
            "",
        ]
    )

    # 3. Collapsible Categorized Commit Log
    if categorized:
        lines.extend(
            [
                "<details>",
                f"<summary>📋 Detailed Commit Log ({len(commits)} commits) / 展开查看完整提交记录</summary>",
                "",
            ]
        )
        for group_title, items in categorized.items():
            lines.append(f"### {group_title}")
            lines.extend(items)
            lines.append("")
        lines.append("</details>")
        lines.append("")

    # 4. Full Changelog compare link
    if prev_tag:
        lines.append(
            f"**Full Changelog**: https://github.com/{repo}/compare/{prev_tag}...{display_tag}"
        )
    else:
        lines.append(
            f"**Full Changelog**: https://github.com/{repo}/commits/{display_tag}"
        )
    lines.append("")

    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate fScrcpy GitHub Release notes.")
    parser.add_argument("--version", required=True, help="Release version without leading v (e.g. 1.0.0-beta.1)")
    parser.add_argument("--tag", default="", help="Git tag name (e.g. v1.0.0-beta.1)")
    parser.add_argument("--repo", default="phcbest/fScrcpy", help="GitHub owner/repo")
    parser.add_argument("--prev-tag", default="", help="Optional previous tag override")
    parser.add_argument("--output", default="", help="Output Markdown file path (stdout if omitted)")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    tag = args.tag or f"v{args.version.lstrip('v')}"
    prev_tag = args.prev_tag or find_previous_tag(repo_root, tag)

    notes = build_release_notes(
        repo_root=repo_root,
        version=args.version,
        tag=tag,
        repo=args.repo,
        prev_tag=prev_tag,
    )

    if args.output:
        out_path = Path(args.output)
        out_path.write_text(notes, encoding="utf-8", newline="\n")
    else:
        sys.stdout.write(notes)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
