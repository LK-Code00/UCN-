#!/usr/bin/env python3
"""
Project Structure Verifier for UCN Plus Android Port
Verifica se a estrutura do projeto Godot está correta
"""

import os
import sys
from pathlib import Path

def check_file(path: Path, description: str) -> bool:
    exists = path.exists()
    status = "✅" if exists else "❌"
    print(f"  {status} {description}: {path.relative_to(project_root)}")
    return exists

def check_dir(path: Path, description: str) -> bool:
    exists = path.exists() and path.is_dir()
    status = "✅" if exists else "❌"
    print(f"  {status} {description}: {path.relative_to(project_root)}/")
    return exists

project_root = Path("/data/data/com.termux/files/home/ucn_plus_port")

print("=" * 60)
print("UCN Plus Android Port - Project Structure Verification")
print("=" * 60)

all_ok = True

# Root files
print("\n📁 ROOT FILES:")
all_ok &= check_file(project_root / "project.godot", "Project config")
all_ok &= check_file(project_root / "export_presets.cfg", "Export presets")
all_ok &= check_file(project_root / "README.md", "README")

# Source structure
print("\n📁 SOURCE STRUCTURE (src/):")
src_dirs = ["autoloads", "scenes", "actors", "ui", "resources"]
for d in src_dirs:
    all_ok &= check_dir(project_root / "src" / d, f"src/{d}")

# Autoloads
print("\n🔧 AUTOLOADS (src/autoloads/):")
autoloads = [
    "GameManager.gd", "AudioManager.gd", "SaveSystem.gd",
    "InputManager.gd", "AssetManager.gd", "RNGManager.gd",
    "AnimatronicManager.gd"
]
for f in autoloads:
    all_ok &= check_file(project_root / "src" / "autoloads" / f, f)

# Scenes
print("\n🎬 SCENES (src/scenes/):")
scenes = [
    "main_menu.tscn", "main_menu.gd",
    "character_select.tscn", "character_select.gd",
    "office.tscn",
    "shop.tscn", "shop.gd",
    "achievements.tscn", "achievements.gd",
    "endings.tscn", "endings.gd",
    "settings.tscn", "settings.gd",
    "game_over.tscn", "game_over.gd",
    "custom_night_setup.tscn", "custom_night_setup.gd"
]
for f in scenes:
    all_ok &= check_file(project_root / "src" / "scenes" / f, f)

# Actors
print("\n🤖 ACTORS (src/actors/):")
actors = [
    "office_systems.gd",
    "camera_system.gd",
]
for f in actors:
    all_ok &= check_file(project_root / "src" / "actors" / f, f)

# Animatronic AI scripts
print("\n🎭 ANIMATRONIC AI (src/actors/animatronics/):")
animatronics = [
    "freddy.gd", "bonnie.gd", "chica.gd", "foxy.gd",
    "golden_freddy.gd", "puppet.gd", "balloon_boy.gd",
    "mangle.gd", "springtrap.gd"
]
for f in animatronics:
    all_ok &= check_file(project_root / "src" / "actors" / "animatronics" / f, f)

# UI
print("\n🎨 UI (src/ui/):")
ui_files = [
    "hud.gd",
    "virtual_buttons.tscn", "virtual_buttons.gd"
]
for f in ui_files:
    all_ok &= check_file(project_root / "src" / "ui" / f, f)

# Resources
print("\n📦 RESOURCES (src/resources/):")
resources = [
    "animatronic_data.gd",
    "animatronic_database.gd",
    "animatronic_instance.gd",
    "camera_maps.gd",
    "shop_data.gd",
    "achievements_data.gd",
    "endings_data.gd"
]
for f in resources:
    all_ok &= check_file(project_root / "src" / "resources" / f, f)

# Assets data
print("\n💾 ASSETS DATA (assets/data/):")
asset_data = [
    "animatronics.tres",
    "camera_maps.tres",
    "shop.tres",
    "achievements.tres",
    "endings.tres"
]
for f in asset_data:
    all_ok &= check_file(project_root / "assets" / "data" / f, f)

# Tools
print("\n🛠️ TOOLS (tools/):")
tools = [
    "extract_dat.py",
    "extract_dat_v2.py",
    "convert_assets.py",
    "build_apk.py",
    "parity_validator.py",
    "verify_project.py"
]
for f in tools:
    all_ok &= check_file(project_root / "tools" / f, f)

# Docs
print("\n📚 DOCS (docs/):")
docs = [
    "AUDIT.md",
    "STACK_DECISION.md",
    "ROADMAP.md",
    "OPTIMIZATION.md",
    "TESTING.md"
]
for f in docs:
    all_ok &= check_file(project_root / "docs" / f, f)

# Summary
print("\n" + "=" * 60)
if all_ok:
    print("✅ ALL CHECKS PASSED - Project structure is complete!")
else:
    print("❌ SOME CHECKS FAILED - Review missing files above")
print("=" * 60)

sys.exit(0 if all_ok else 1)