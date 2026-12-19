#!/usr/bin/env python3
"""Generate or update an AltStore / SideStore compatible apps.json source feed for Chrono Isle."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any


def load_existing_source(path: Path) -> dict[str, Any]:
    if path.exists():
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                return data
        except Exception:
            pass
    return {}


def build_source(args: argparse.Namespace) -> dict[str, Any]:
    source_path = Path(args.source_json)
    source = load_existing_source(source_path)

    source["name"] = "Chrono Isle"
    source["identifier"] = "com.phonebia.isle.sidestore.source"
    source["subtitle"] = "微縮奇蹟島 × 3D / 2.5D 專注空島防線"
    source["description"] = "Phonebia Plan B：Chrono Isle 官方自動更新源（由 GitHub Actions 自動打包與同步）。"
    source["tintColor"] = "#F59E0B"
    if args.source_url:
        source["sourceURL"] = args.source_url
    if args.icon_url:
        source["iconURL"] = args.icon_url
    source.setdefault("news", [])

    apps = source.get("apps")
    if not isinstance(apps, list):
        apps = []

    app_entry: dict[str, Any] | None = None
    for item in apps:
        if isinstance(item, dict) and item.get("bundleIdentifier") == "com.phonebia.isle":
            app_entry = item
            break

    if app_entry is None:
        app_entry = {
            "name": "Chrono Isle",
            "bundleIdentifier": "com.phonebia.isle",
            "developerName": "LucasLee0327",
            "category": "utilities",
            "versions": [],
        }
        apps.insert(0, app_entry)

    app_entry["subtitle"] = "3D 浮空島 / 2.5D 移軸海島 × 開工建造計時 × 爆笑怪獸防線"
    app_entry["localizedDescription"] = (
        "Chrono Isle（Phonebia Plan B）將每次專注化為空島上的獨立建築物件。"
        "支援 SceneKit 3D 浮空島與 SpriteKit 2.5D 移軸海島雙引擎切換、20 款奇蹟建築圖鑑、"
        "四階稀有度保底開箱、L0–L4 防麻木階梯與巨型大拇指怪獸踩踏、閃卡與學習 App 導流贖回、"
        "行為洞察、年度島嶼回顧、Widgets/動態島與 Safari 網站封鎖。"
    )
    app_entry["tintColor"] = "#F59E0B"

    if args.icon_url:
        app_entry["iconURL"] = args.icon_url

    app_entry["appPermissions"] = {
        "entitlements": [
            "com.apple.security.application-groups",
        ],
        "privacy": {
            "NSMicrophoneUsageDescription": "Chrono Isle 需要麥克風權限，讓您直接在 App 內錄製專屬的自訂語音提醒音（錄音僅儲存在本機裝置中）。",
            "NSCameraUsageDescription": "Chrono Isle 需要相機權限，僅用於 L4 選配模式掃描你預先列印的實體 QR Code 鑰匙解除鎖定。",
            "NSAlarmKitUsageDescription": "Chrono Isle 需要鬧鐘權限，用於在你的開工建造計時完工或緊急通行證到期時可靠喚醒提醒。",
        },
    }

    existing_versions = app_entry.get("versions")
    if not isinstance(existing_versions, list):
        existing_versions = []

    new_entry = {
        "version": str(args.version),
        "buildVersion": str(args.build),
        "date": str(args.date),
        "localizedDescription": args.description or f"Chrono Isle v{args.version} (Build {args.build})",
        "downloadURL": str(args.download_url),
        "size": int(args.size),
        "minOSVersion": str(args.min_os),
    }

    filtered = [
        v
        for v in existing_versions
        if isinstance(v, dict)
        and not (
            str(v.get("version")) == str(args.version)
            and str(v.get("buildVersion")) == str(args.build)
        )
    ]
    filtered.insert(0, new_entry)
    app_entry["versions"] = filtered[: max(1, int(args.max_versions))]

    source["apps"] = apps
    return source


def main() -> None:
    parser = argparse.ArgumentParser(description="Update SideStore apps.json source file.")
    parser.add_argument("--source-json", required=True, help="Path to apps.json")
    parser.add_argument("--version", required=True, help="Marketing version")
    parser.add_argument("--build", required=True, help="Build number")
    parser.add_argument("--date", required=True, help="Release ISO-8601 date")
    parser.add_argument("--download-url", required=True, help="Direct IPA download URL")
    parser.add_argument("--size", required=True, type=int, help="IPA size in bytes")
    parser.add_argument("--description", default="", help="Release notes")
    parser.add_argument("--source-url", default="", help="Public URL to apps.json")
    parser.add_argument("--icon-url", default="", help="Public URL to icon PNG")
    parser.add_argument("--min-os", default="18.0", help="Minimum iOS version")
    parser.add_argument("--max-versions", default=15, type=int, help="Max versions to keep")
    args = parser.parse_args()

    out_path = Path(args.source_json)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    source = build_source(args)
    out_path.write_text(json.dumps(source, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Updated {out_path} -> v{args.version} (build {args.build})")


if __name__ == "__main__":
    main()
