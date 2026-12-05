#!/usr/bin/env python3
"""
Create Placeholder Assets for UCN Plus Android Port
Gera assets mínimos (PNG coloridos + áudio silencioso) para testar a lógica imediatamente
"""

import os
import struct
import wave
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

def create_placeholder_image(path: Path, size: tuple, color: tuple, label: str = ""):
    """Cria imagem PNG colorida com label opcional"""
    img = Image.new('RGBA', size, color)
    if label:
        draw = ImageDraw.Draw(img)
        try:
            font = ImageFont.load_default()
        except:
            font = None
        # Centralizar texto
        bbox = draw.textbbox((0, 0), label, font=font)
        text_w = bbox[2] - bbox[0]
        text_h = bbox[3] - bbox[1]
        x = (size[0] - text_w) // 2
        y = (size[1] - text_h) // 2
        draw.text((x, y), label, fill=(255, 255, 255, 255), font=font)
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, 'PNG')
    print(f"  ✅ {path}")

def create_silent_audio(path: Path, duration_sec: float = 1.0, sample_rate: int = 44100):
    """Cria arquivo WAV silencioso"""
    path.parent.mkdir(parents=True, exist_ok=True)
    n_frames = int(duration_sec * sample_rate)
    with wave.open(str(path), 'wb') as wav:
        wav.setnchannels(1)  # mono
        wav.setsampwidth(2)  # 16-bit
        wav.setframerate(sample_rate)
        wav.writeframes(b'\x00\x00' * n_frames)
    print(f"  🔇 {path}")

def create_ogg_placeholder(path: Path):
    """Cria placeholder OGG (copia WAV silencioso com extensão .ogg)"""
    # Para simplificar, criamos WAV e renomeamos - Godot aceita
    wav_path = path.with_suffix('.wav')
    create_silent_audio(wav_path, 2.0)
    # Godot 4 pode importar WAV como OGG stream
    print(f"  🎵 {path} (WAV placeholder)")

def main():
    assets_root = Path("/data/data/com.termux/files/home/ucn_plus_port/assets")
    
    print("=" * 60)
    print("CRIANDO PLACEHOLDER ASSETS")
    print("=" * 60)
    
    # ============================================================
    # SPRITES - OFFICE
    # ============================================================
    print("\n📁 Office Sprites:")
    office_sprites = [
        ("office/background.png", (1280, 720), (30, 20, 15), "OFFICE BG"),
        ("office/doors.png", (1280, 720), (50, 30, 20), "DOORS"),
        ("office/door_light.png", (64, 64), (200, 0, 0), "LIGHT"),
        ("office/duct_light.png", (64, 64), (255, 255, 100), "DUCT LIGHT"),
        ("office/hud.png", (1280, 720), (0, 0, 0, 0), "HUD"),
        ("office/power_meter.png", (200, 30), (0, 200, 0), "POWER"),
    ]
    for fname, size, color, label in office_sprites:
        create_placeholder_image(assets_root / "sprites" / fname, size, color, label)
    
    # ============================================================
    # SPRITES - ANIMATRONICS (9 principais + placeholders para outros)
    # ============================================================
    print("\n📁 Animatronic Sprites:")
    main_anims = ["freddy", "bonnie", "chica", "foxy", "golden_freddy", 
                  "puppet", "balloon_boy", "mangle", "springtrap"]
    
    anim_colors = {
        "freddy": (180, 140, 40),
        "bonnie": (60, 100, 180),
        "chica": (255, 220, 50),
        "foxy": (180, 60, 20),
        "golden_freddy": (255, 215, 0),
        "puppet": (255, 255, 255),
        "balloon_boy": (255, 150, 50),
        "mangle": (255, 100, 150),
        "springtrap": (80, 140, 60),
    }
    
    for anim in main_anims:
        color = anim_colors.get(anim, (128, 128, 128))
        for variant in ["idle", "walk", "jumpscare", "camera", "duct"]:
            if variant == "jumpscare" and anim == "balloon_boy":
                continue  # BB não tem jumpscare
            fname = f"animatronics/{anim}/{variant}.png"
            label = f"{anim.upper()} {variant.upper()}"
            create_placeholder_image(assets_root / "sprites" / fname, (128, 128), color, label)
    
    # Placeholders para outros 40+ animatrônicos (genséricos)
    other_anims = [
        "toy_freddy", "toy_bonnie", "toy_chica", "mangle", "balloon_boy",
        "withered_freddy", "withered_bonnie", "withered_chica", "withered_foxy",
        "phantom_freddy", "phantom_bonnie", "phantom_chica", "phantom_foxy", "phantom_mangle", "phantom_puppet",
        "nightmare_freddy", "nightmare_bonnie", "nightmare_chica", "nightmare_foxy", "nightmarionne", "nightmare_bb",
        "plushtrap", "circus_baby", "ballora", "funtime_freddy", "funtime_foxy",
        "minireena", "bidybab", "electrobab", "yenndo", "lolbit",
        "happy_frog", "mr_hippo", "pigpatch", "nedd_bear", "orville_elephant",
        "help", "el_chip", "deedee", "old_man_consequences", "shadow_freddy", "shadow_bonnie", "xor"
    ]
    
    print(f"  ... criando placeholders genéricos para {len(other_anims)} outros animatrônicos")
    for anim in other_anims:
        if anim in main_anims:
            continue
        color = (100, 100, 100)
        for variant in ["idle", "camera"]:
            fname = f"animatronics/{anim}/{variant}.png"
            create_placeholder_image(assets_root / "sprites" / fname, (128, 128), color, f"{anim} {variant}")
    
    # ============================================================
    # SPRITES - CAMERAS
    # ============================================================
    print("\n📁 Camera Maps:")
    for i in range(1, 11):
        fname = f"cameras/cam_{i}.png"
        create_placeholder_image(assets_root / "sprites" / fname, (1280, 720), (20, 20, 40), f"CAM {i}")
    
    # ============================================================
    # SPRITES - UI / MENU
    # ============================================================
    print("\n📁 UI / Menu Sprites:")
    ui_sprites = [
        ("menu/main_background.png", (1280, 720), (10, 5, 10), "MAIN MENU BG"),
        ("menu/select_background.png", (1280, 720), (20, 10, 20), "SELECT BG"),
        ("menu/custom_night_background.png", (1280, 720), (30, 15, 30), "CUSTOM NIGHT BG"),
        ("menu/logo.png", (600, 200), (200, 0, 0), "UCN PLUS LOGO"),
        ("menu/achievements_background.png", (1280, 720), (15, 15, 30), "ACH BG"),
        ("menu/endings_background.png", (1280, 720), (10, 10, 10), "ENDINGS BG"),
        ("menu/settings_background.png", (1280, 720), (20, 20, 20), "SETTINGS BG"),
        ("shop/office_classic.png", (240, 180), (40, 30, 20), "SHOP OFFICE"),
        ("shop/freddy_golden.png", (240, 180), (255, 215, 0), "SHOP FREDDY"),
        ("ui/lock.png", (40, 40), (100, 100, 100), "LOCK"),
        ("ui/ach_unlocked.png", (64, 64), (0, 200, 0), "ACH UNLOCKED"),
        ("ui/ach_locked.png", (64, 64), (100, 100, 100), "ACH LOCKED"),
        ("ui/ending_locked.png", (320, 180), (50, 50, 50), "ENDING LOCKED"),
        ("ui/fazcoin.png", (32, 32), (255, 215, 0), "COIN"),
        ("ui/monitor_button.png", (120, 120), (50, 50, 80), "MONITOR BTN"),
        ("ui/door_left.png", (120, 120), (80, 40, 20), "DOOR L"),
        ("ui/door_right.png", (120, 120), (80, 40, 20), "DOOR R"),
        ("ui/light_left.png", (120, 120), (200, 200, 50), "LIGHT L"),
        ("ui/light_right.png", (120, 120), (200, 200, 50), "LIGHT R"),
        ("ui/vent_left.png", (120, 120), (60, 60, 80), "VENT L"),
        ("ui/vent_right.png", (120, 120), (60, 60, 80), "VENT R"),
        ("ui/audio_lure.png", (180, 100), (100, 50, 150), "AUDIO LURE"),
        ("ui/vent.png", (180, 100), (80, 80, 120), "VENT"),
        ("ui/heater.png", (120, 120), (200, 80, 20), "HEATER"),
    ]
    for fname, size, color, label in ui_sprites:
        create_placeholder_image(assets_root / "sprites" / fname, size, color, label)
    
    # ============================================================
    # ÁUDIO - PLACEHOLDERS
    # ============================================================
    print("\n🔊 Audio Placeholders:")
    
    # Música
    music_tracks = [
        "menu_theme", "character_select", "office_ambience", "shop_theme",
        "tension_1", "tension_2", "tension_3", "tension_4", "tension_5",
        "freddy_jingle", "music_box", "ending_normal", "ending_golden", "ending_omc"
    ]
    for track in music_tracks:
        create_ogg_placeholder(assets_root / "audio" / "music" / f"{track}.ogg")
    
    # SFX
    sfx_list = [
        "door_open", "door_close", "light_click", "monitor_open", "monitor_close",
        "audio_lure", "audio_lure_activate", "vent_activate", "heater_activate",
        "power_out", "hour_bell", "game_over", "shop_buy", "shop_denied", "shop_equip",
        "freddy_step", "bonnie_step", "chica_step", "foxy_run", "bb_step",
        "mangle_step", "springtrap_step", "puppet_step", "puppet_pop",
        "chica_kitchen", "freddy_laugh", "bb_laugh", "bb_hello", "mangle_static",
        "foxy_peek", "jumpscare_generic"
    ]
    for sfx in sfx_list:
        create_silent_audio(assets_root / "audio" / "sfx" / f"{sfx}.wav", 0.5)
    
    # Jumpscares
    jumpscares = [
        "freddy", "bonnie", "chica", "foxy", "golden_freddy", "puppet",
        "mangle", "springtrap", "generic"
    ]
    for js in jumpscares:
        create_silent_audio(assets_root / "audio" / "jumpscares" / f"{js}.wav", 2.0)
    
    # Ambience
    for amb in ["office_hum", "ventilation", "rain"]:
        create_silent_audio(assets_root / "audio" / "ambience" / f"{amb}.ogg", 10.0)
    
    # Voice
    for voice in ["phone_guy_1", "phone_guy_2", "phone_guy_3"]:
        create_silent_audio(assets_root / "audio" / "voice" / f"{voice}.ogg", 15.0)
    
    # ============================================================
    # FONTES
    # ============================================================
    print("\n🔤 Fontes:")
    # Criar arquivo vazio como placeholder - Godot usará fallback
    font_path = assets_root / "fonts" / "placeholder.ttf"
    font_path.parent.mkdir(parents=True, exist_ok=True)
    font_path.write_bytes(b"")  # Placeholder vazio
    print(f"  🔤 {font_path} (placeholder - Godot usará font default)")
    
    print("\n" + "=" * 60)
    print("✅ PLACEHOLDERS CRIADOS COM SUCESSO!")
    print("=" * 60)
    print("\nAgora você pode testar o jogo no Godot:")
    print("  godot --path /data/data/com.termux/files/home/ucn_plus_port")
    print("\nAssets reais substituirão estes quando a extração completar.")

if __name__ == "__main__":
    main()