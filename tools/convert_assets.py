#!/usr/bin/env python3
"""
Asset Converter para Godot 4
Converte assets extraídos do Clickteam para formatos otimizados para Godot/Android
"""

import os
import sys
import json
import shutil
from pathlib import Path
from typing import Dict, List, Optional
from PIL import Image
import subprocess

class AssetConverter:
    def __init__(self, assets_dir: str, godot_project_dir: str):
        self.assets_dir = Path(assets_dir)
        self.godot_dir = Path(godot_project_dir)
        self.godot_assets_dir = self.godot_dir / "assets"
        self.godot_assets_dir.mkdir(parents=True, exist_ok=True)
        
        # Subdiretórios Godot
        self.sprites_dir = self.godot_assets_dir / "sprites"
        self.audio_dir = self.godot_assets_dir / "audio"
        self.fonts_dir = self.godot_assets_dir / "fonts"
        self.data_dir = self.godot_assets_dir / "data"
        
        for d in [self.sprites_dir, self.audio_dir, self.fonts_dir, self.data_dir]:
            d.mkdir(parents=True, exist_ok=True)
        
        self.manifest_path = self.assets_dir / "manifest.json"
        self.manifest = None
        self.conversion_log = []

    def load_manifest(self):
        with open(self.manifest_path, 'r', encoding='utf-8') as f:
            self.manifest = json.load(f)

    def convert_images(self):
        """Converte imagens para PNG otimizado e cria atlases"""
        print("Convertendo imagens...")
        
        image_assets = [a for a in self.manifest['assets'] if a['type'] == 'image']
        print(f"  Encontradas {len(image_assets)} imagens")
        
        for asset in image_assets:
            src = self.assets_dir / asset['output_path']
            if not src.exists():
                print(f"  AVISO: {src} não encontrado")
                continue
            
            try:
                # Abrir e converter
                with Image.open(src) as img:
                    # Converter para RGBA se necessário
                    if img.mode not in ('RGBA', 'RGB'):
                        img = img.convert('RGBA')
                    
                    # Salvar como PNG otimizado
                    dst = self.sprites_dir / f"{asset['name']}.png"
                    img.save(dst, 'PNG', optimize=True, compress_level=9)
                    
                    self.conversion_log.append({
                        'source': str(src),
                        'dest': str(dst.relative_to(self.godot_dir)),
                        'size': img.size,
                        'mode': img.mode,
                        'bytes': dst.stat().st_size
                    })
                    
            except Exception as e:
                print(f"  ERRO convertendo {asset['name']}: {e}")

    def convert_audio(self):
        """Converte áudio para OGG Vorbis (música) ou WAV (SFX curtos)"""
        print("Convertendo áudio...")
        
        audio_assets = [a for a in self.manifest['assets'] if a['type'] == 'audio']
        print(f"  Encontrados {len(audio_assets)} arquivos de áudio")
        
        for asset in audio_assets:
            src = self.assets_dir / asset['output_path']
            if not src.exists():
                continue
            
            # Heurística: > 30 segundos = música (OGG), senão SFX (WAV)
            # TODO: detectar duração real
            size_mb = asset['decompressed_size'] / (1024*1024)
            is_music = size_mb > 0.5  # Aproximado
            
            if is_music:
                dst = self.audio_dir / "music" / f"{asset['name']}.ogg"
                dst.parent.mkdir(exist_ok=True)
                # Usar ffmpeg para converter para OGG Vorbis
                self._convert_with_ffmpeg(src, dst, ['-c:a', 'libvorbis', '-q:a', '5'])
            else:
                dst = self.audio_dir / "sfx" / f"{asset['name']}.wav"
                dst.parent.mkdir(exist_ok=True)
                shutil.copy2(src, dst)
            
            self.conversion_log.append({
                'source': str(src),
                'dest': str(dst.relative_to(self.godot_dir)),
                'type': 'music' if is_music else 'sfx',
                'bytes': dst.stat().st_size
            })

    def convert_fonts(self):
        """Copia fontes TTF/OTF"""
        print("Convertendo fontes...")
        
        font_assets = [a for a in self.manifest['assets'] if a['type'] == 'font']
        print(f"  Encontradas {len(font_assets)} fontes")
        
        for asset in font_assets:
            src = self.assets_dir / asset['output_path']
            if not src.exists():
                continue
            
            dst = self.fonts_dir / f"{asset['name']}.ttf"
            shutil.copy2(src, dst)
            
            self.conversion_log.append({
                'source': str(src),
                'dest': str(dst.relative_to(self.godot_dir)),
                'bytes': dst.stat().st_size
            })

    def convert_data(self):
        """Converte dados estruturados para JSON/CSV legíveis"""
        print("Convertendo dados...")
        
        data_assets = [a for a in self.manifest['assets'] if a['type'] in ('data', 'text')]
        print(f"  Encontrados {len(data_assets)} arquivos de dados")
        
        for asset in data_assets:
            src = self.assets_dir / asset['output_path']
            if not src.exists():
                continue
            
            # Tentar decodificar como texto
            try:
                with open(src, 'rb') as f:
                    data = f.read()
                
                # UTF-16LE strings (comum no Clickteam)
                if asset['metadata'].get('first_bytes', '').startswith('fffe') or b'\x00' in data[:100]:
                    text = data.decode('utf-16le', errors='ignore').rstrip('\x00')
                    dst = self.data_dir / f"{asset['name']}.txt"
                    with open(dst, 'w', encoding='utf-8') as f:
                        f.write(text)
                else:
                    # Copiar binário
                    dst = self.data_dir / f"{asset['name']}.bin"
                    shutil.copy2(src, dst)
                
                self.conversion_log.append({
                    'source': str(src),
                    'dest': str(dst.relative_to(self.godot_dir)),
                    'bytes': dst.stat().st_size
                })
            except Exception as e:
                print(f"  ERRO convertendo {asset['name']}: {e}")

    def _convert_with_ffmpeg(self, src: Path, dst: Path, extra_args: List[str]):
        """Converte áudio usando ffmpeg"""
        cmd = ['ffmpeg', '-y', '-i', str(src)] + extra_args + [str(dst)]
        try:
            subprocess.run(cmd, check=True, capture_output=True)
        except subprocess.CalledProcessError as e:
            print(f"  ffmpeg falhou para {src}: {e.stderr.decode()}")
            # Fallback: copiar original
            shutil.copy2(src, dst)

    def create_texture_atlases(self):
        """Cria atlases de textura usando Godot's TexturePacker (via script)"""
        print("Criando atlases de textura...")
        
        # Agrupar sprites por prefixo/nome base
        sprite_groups: Dict[str, List[Path]] = {}
        
        for log in self.conversion_log:
            if log['dest'].startswith('assets/sprites/'):
                path = self.godot_dir / log['dest']
                # Extrair grupo do nome (ex: "freddy_idle_001" -> "freddy")
                name = path.stem
                parts = name.split('_')
                if len(parts) > 1:
                    group = parts[0]
                else:
                    group = 'misc'
                
                if group not in sprite_groups:
                    sprite_groups[group] = []
                sprite_groups[group].append(path)
        
        # Gerar script GDScript para TexturePacker
        packer_script = self.godot_dir / "tools" / "create_atlases.gd"
        packer_script.parent.mkdir(exist_ok=True)
        
        with open(packer_script, 'w') as f:
            f.write(self._generate_atlas_script(sprite_groups))
        
        print(f"  Script de atlas gerado: {packer_script}")
        print("  Execute no Godot: godot --headless -s tools/create_atlases.gd")

    def _generate_atlas_script(self, groups: Dict[str, List[Path]]) -> str:
        lines = [
            "@tool",
            "extends EditorScript",
            "",
            "func _run():",
            "    var atlas_dir = \"res://assets/sprites/atlases/\"",
            "    DirAccess.make_dir_recursive_absolute(atlas_dir)",
        ]
        
        for group, sprites in groups.items():
            if len(sprites) < 2:
                continue  # Não vale a pena atlas para 1 sprite
            
            lines.append(f"    # Atlas: {group} ({len(sprites)} sprites)")
            lines.append(f"    var atlas_{group} = TextureAtlas.new()")
            
            for sprite in sprites:
                rel_path = sprite.relative_to(self.godot_dir).as_posix()
                lines.append(f'    atlas_{group}.add_texture(load("res://{rel_path}"))')
            
            lines.append(f'    var atlas_tex = atlas_{group}.create_atlas(2048, 2048, true)')
            lines.append(f'    ResourceSaver.save(atlas_tex, "res://assets/sprites/atlases/{group}.tres")')
        
        return '\n'.join(lines)

    def generate_godot_import_config(self):
        """Gera configurações de importação para Godot"""
        print("Gerando configs de importação Godot...")
        
        import_config = {
            'sprites': {
                'compress/mode': 2,  # VRAM Compressed (ETC2/ASTC)
                'compress/lossy_quality': 0.7,
                'mipmaps/generate': False,
                'flags/filter': True,
                'flags/repeat': False,
            },
            'audio/music': {
                'loop': True,
                'loop_offset': 0.0,
                'bpm': 0,
                'beat_count': 0,
                'bar_beats': 4,
            },
            'audio/sfx': {
                'loop': False,
                'max_length': 0,
            }
        }
        
        # Salvar como recurso Godot
        import_path = self.godot_dir / "import_presets.json"
        with open(import_path, 'w') as f:
            json.dump(import_config, f, indent=2)

    def run_all(self):
        self.load_manifest()
        self.convert_images()
        self.convert_audio()
        self.convert_fonts()
        self.convert_data()
        self.create_texture_atlases()
        self.generate_godot_import_config()
        
        # Salvar log de conversão
        log_path = self.godot_dir / "conversion_log.json"
        with open(log_path, 'w') as f:
            json.dump(self.conversion_log, f, indent=2)
        
        print(f"\nConversão concluída! Log: {log_path}")


def main():
    import argparse
    parser = argparse.ArgumentParser(description='Convert extracted assets for Godot')
    parser.add_argument('assets_dir', help='Diretório com assets extraídos (contém manifest.json)')
    parser.add_argument('godot_project', help='Diretório do projeto Godot')
    args = parser.parse_args()
    
    converter = AssetConverter(args.assets_dir, args.godot_project)
    converter.run_all()


if __name__ == '__main__':
    main()