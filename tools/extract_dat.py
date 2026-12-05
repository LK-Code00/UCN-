#!/usr/bin/env python3
"""
Clickteam Fusion .dat (PAMU format) Extractor
Para o projeto UCN Plus Port - Android

Extrai todos os assets (sprites, áudio, dados) do arquivo .dat de 1.6 GB
"""

import os
import sys
import struct
import zlib
import json
import hashlib
from pathlib import Path
from typing import BinaryIO, Generator, Optional, List, Dict, Any
from dataclasses import dataclass, asdict
from datetime import datetime

# ============================================================================
# ESTRUTURAS DE DADOS
# ============================================================================

@dataclass
class DatHeader:
    magic: bytes
    file_id: int
    unk1: int
    unk2: int
    num_chunks: int
    padding: bytes
    pamu_marker: bytes
    runtime_version: int
    unk3: int
    num_entries: int
    first_data_offset: int
    size1: int
    size2: int
    size3: int
    unk4: int

@dataclass
class TocEntry:
    index: int
    offset: int
    compressed_size: int
    decompressed_size: int
    flags: int
    name_hash: int
    entry_type: int
    data: bytes = b''

@dataclass
class ExtractedAsset:
    index: int
    name: str
    type: str
    offset: int
    compressed_size: int
    decompressed_size: int
    sha256: str
    output_path: str
    metadata: Dict[str, Any]

# ============================================================================
# PARSER DO FORMATO PAMU
# ============================================================================

class ClickteamDatExtractor:
    def __init__(self, dat_path: str, output_dir: str):
        self.dat_path = Path(dat_path)
        self.output_dir = Path(output_dir)
        self.output_dir.mkdir(parents=True, exist_ok=True)
        
        self.header: Optional[DatHeader] = None
        self.toc_entries: List[TocEntry] = []
        self.extracted_assets: List[ExtractedAsset] = []
        
        # Stats
        self.total_streams = 0
        self.successful_extractions = 0
        self.failed_extractions = 0
        self.total_bytes_extracted = 0

    def read_header(self, f: BinaryIO) -> DatHeader:
        """Lê e valida o header PAMU"""
        f.seek(0)
        
        magic = f.read(4)
        if magic != b'wwww':
            raise ValueError(f"Magic inválido: {magic!r}, esperado b'wwww'")
        
        file_id = struct.unpack('<I', f.read(4))[0]
        unk1 = struct.unpack('<I', f.read(4))[0]
        unk2 = struct.unpack('<I', f.read(4))[0]
        num_chunks = struct.unpack('<I', f.read(4))[0]
        padding = f.read(12)  # 3 x 4 bytes zeros
        
        pamu = f.read(4)
        if pamu != b'PAMU':
            raise ValueError(f"Marcador PAMU não encontrado: {pamu!r}")
        
        runtime_version = struct.unpack('<H', f.read(2))[0]
        unk3 = struct.unpack('<H', f.read(2))[0]
        num_entries = struct.unpack('<I', f.read(4))[0]
        first_data_offset = struct.unpack('<I', f.read(4))[0]
        size1 = struct.unpack('<I', f.read(4))[0]
        size2 = struct.unpack('<I', f.read(4))[0]
        size3 = struct.unpack('<I', f.read(4))[0]
        unk4 = struct.unpack('<I', f.read(4))[0]
        
        return DatHeader(
            magic=magic, file_id=file_id, unk1=unk1, unk2=unk2,
            num_chunks=num_chunks, padding=padding, pamu_marker=pamu,
            runtime_version=runtime_version, unk3=unk3, num_entries=num_entries,
            first_data_offset=first_data_offset, size1=size1, size2=size2,
            size3=size3, unk4=unk4
        )

    def find_zlib_streams(self, f: BinaryIO, start_offset: int, max_scan: int = 1000000) -> List[int]:
        """Encontra todos os streams zlib no arquivo"""
        f.seek(start_offset)
        data = f.read(max_scan)
        
        streams = []
        for i in range(len(data) - 1):
            if data[i] == 0x78 and data[i+1] in (0x9c, 0xda, 0x01, 0x5e, 0x2e):
                streams.append(start_offset + i)
        
        return streams

    def try_decompress_at(self, f: BinaryIO, offset: int, max_read: int = 1024*1024) -> Optional[bytes]:
        """Tenta descomprimir stream zlib no offset dado"""
        f.seek(offset)
        compressed = f.read(max_read)
        
        if len(compressed) < 2:
            return None
            
        if compressed[0] != 0x78 or compressed[1] not in (0x9c, 0xda, 0x01, 0x5e, 0x2e):
            return None
        
        try:
            # Tentar descomprimir com wbits automático
            decompressed = zlib.decompress(compressed)
            return decompressed
        except zlib.error:
            # Tentar com wbits negativo (raw deflate)
            try:
                decompressed = zlib.decompress(compressed, -zlib.MAX_WBITS)
                return decompressed
            except zlib.error:
                pass
        except Exception:
            pass
        
        return None

    def scan_all_streams(self, f: BinaryIO) -> List[Dict]:
        """Escaneia o arquivo inteiro procurando streams zlib válidos"""
        print("Escaneando streams zlib no arquivo completo...")
        file_size = self.dat_path.stat().st_size
        
        # Ler em chunks para não estourar memória
        chunk_size = 1024 * 1024  # 1 MB por vez
        streams = []
        
        for chunk_start in range(0, file_size, chunk_size):
            f.seek(chunk_start)
            chunk = f.read(min(chunk_size, file_size - chunk_start))
            
            for i in range(len(chunk) - 1):
                if chunk[i] == 0x78 and chunk[i+1] in (0x9c, 0xda, 0x01, 0x5e, 0x2e):
                    abs_offset = chunk_start + i
                    # Tentar descomprimir
                    decomp = self.try_decompress_at(f, abs_offset)
                    if decomp and len(decomp) > 4:
                        streams.append({
                            'offset': abs_offset,
                            'decompressed_size': len(decomp),
                            'preview': decomp[:64]
                        })
            
            # Progress
            if chunk_start % (100 * 1024 * 1024) == 0:
                pct = (chunk_start / file_size) * 100
                print(f"  Progresso: {pct:.1f}% ({len(streams)} streams encontrados)")
        
        print(f"Total de streams zlib válidos encontrados: {len(streams)}")
        return streams

    def extract_stream(self, f: BinaryIO, offset: int, index: int) -> Optional[bytes]:
        """Extrai um stream específico"""
        decomp = self.try_decompress_at(f, offset)
        return decomp

    def classify_asset(self, data: bytes, index: int) -> tuple:
        """Classifica o tipo de asset baseado no conteúdo"""
        # Assinaturas conhecidas
        if data.startswith(b'\x89PNG\r\n\x1a\n'):
            return 'image', 'png'
        elif data.startswith(b'\xff\xd8\xff'):
            return 'image', 'jpg'
        elif data.startswith(b'RIFF') and b'WAVE' in data[:16]:
            return 'audio', 'wav'
        elif data.startswith(b'OggS'):
            return 'audio', 'ogg'
        elif data.startswith(b'ID3') or data.startswith(b'\xff\xfb') or data.startswith(b'\xff\xf3'):
            return 'audio', 'mp3'
        elif data.startswith(b'fLaC'):
            return 'audio', 'flac'
        elif data.startswith(b'BM'):
            return 'image', 'bmp'
        elif data.startswith(b'GIF87a') or data.startswith(b'GIF89a'):
            return 'image', 'gif'
        elif data.startswith(b'TTF') or data.startswith(b'OTTO') or (len(data) > 4 and struct.unpack('<I', data[:4])[0] == 0x00010000):
            return 'font', 'ttf'
        elif b'PAMU' in data[:100] or b'Clickteam' in data[:200]:
            return 'data', 'clickteam_meta'
        elif all(32 <= b < 127 or b in (0, 9, 10, 13) for b in data[:min(200, len(data))]):
            # Provavelmente texto (UTF-8 ou UTF-16LE)
            try:
                text = data.decode('utf-16le').rstrip('\x00')
                if len(text) > 2 and all(ord(c) < 128 or c.isprintable() for c in text):
                    return 'text', 'utf16le'
            except:
                pass
            try:
                text = data.decode('utf-8').rstrip('\x00')
                if len(text) > 2 and all(c.isprintable() or c in '\n\r\t' for c in text):
                    return 'text', 'utf8'
            except:
                pass
        
        # Verificar se parece com dados estruturados (números pequenos repetidos)
        if len(data) > 16:
            shorts = struct.unpack(f'<{len(data)//2}H', data[:len(data)//2*2])
            if all(s < 10000 for s in shorts[:20]):
                return 'data', 'struct_array'
        
        return 'unknown', 'bin'

    def save_asset(self, data: bytes, index: int, asset_type: str, ext: str, offset: int) -> ExtractedAsset:
        """Salva asset extraído e retorna metadata"""
        # Hash para deduplicação
        sha256 = hashlib.sha256(data).hexdigest()[:16]
        
        # Nome baseado no tipo e índice
        type_names = {
            'image': 'sprite',
            'audio': 'sound',
            'font': 'font',
            'text': 'string',
            'data': 'data',
            'unknown': 'unknown'
        }
        base_name = type_names.get(asset_type, 'asset')
        filename = f"{base_name}_{index:05d}_{sha256}.{ext}"
        
        # Subdiretório por tipo
        subdir = self.output_dir / asset_type
        subdir.mkdir(exist_ok=True)
        output_path = subdir / filename
        
        # Salvar
        with open(output_path, 'wb') as f:
            f.write(data)
        
        # Metadata
        asset = ExtractedAsset(
            index=index,
            name=filename,
            type=asset_type,
            offset=offset,
            compressed_size=0,  # Preenchido depois
            decompressed_size=len(data),
            sha256=sha256,
            output_path=str(output_path.relative_to(self.output_dir)),
            metadata={
                'extraction_time': datetime.now().isoformat(),
                'first_bytes': data[:32].hex() if len(data) >= 32 else data.hex()
            }
        )
        
        return asset

    def run_extraction(self, full_scan: bool = True):
        """Executa extração completa"""
        print(f"=== Clickteam Fusion .dat Extractor ===")
        print(f"Arquivo: {self.dat_path}")
        print(f"Saída: {self.output_dir}")
        print(f"Tamanho: {self.dat_path.stat().st_size / (1024**3):.2f} GB")
        print()
        
        with open(self.dat_path, 'rb') as f:
            # 1. Ler header
            print("1. Lendo header PAMU...")
            self.header = self.read_header(f)
            print(f"   Magic: {self.header.magic}")
            print(f"   Runtime Version: {self.header.runtime_version} (Fusion 2.5 R{self.header.runtime_version//100}.{self.header.runtime_version%100})")
            print(f"   Entradas TOC: {self.header.num_entries}")
            print(f"   Primeiro data offset: 0x{self.header.first_data_offset:X}")
            
            # 2. Escanear streams
            if full_scan:
                print("\n2. Escaneando streams zlib (pode demorar em 1.6 GB)...")
                streams = self.scan_all_streams(f)
            else:
                # Scan rápido apenas nos primeiros 100MB
                print("\n2. Escaneamento rápido (primeiros 100MB)...")
                f.seek(0)
                streams = self.scan_all_streams(f)  # TODO: limitar
            
            self.total_streams = len(streams)
            print(f"   Streams válidos: {self.total_streams}")
            
            # 3. Extrair cada stream
            print("\n3. Extraindo assets...")
            for i, stream_info in enumerate(streams):
                offset = stream_info['offset']
                decomp = self.extract_stream(f, offset, i)
                
                if decomp:
                    asset_type, ext = self.classify_asset(decomp, i)
                    asset = self.save_asset(decomp, i, asset_type, ext, offset)
                    asset.compressed_size = 0  # TODO: calcular tamanho comprimido real
                    self.extracted_assets.append(asset)
                    self.successful_extractions += 1
                    self.total_bytes_extracted += len(decomp)
                    
                    if (i + 1) % 100 == 0:
                        print(f"   [{i+1}/{self.total_streams}] {asset_type}/{ext} - {len(decomp)} bytes")
                else:
                    self.failed_extractions += 1
                    if (i + 1) % 100 == 0:
                        print(f"   [{i+1}/{self.total_streams}] FALHOU no offset 0x{offset:X}")
            
            # 4. Gerar manifest
            print("\n4. Gerando manifest...")
            self.generate_manifest()
            
            # 5. Resumo
            print("\n=== EXTRAÇÃO CONCLUÍDA ===")
            print(f"Streams totais: {self.total_streams}")
            print(f"Sucessos: {self.successful_extractions}")
            print(f"Falhas: {self.failed_extractions}")
            print(f"Bytes extraídos: {self.total_bytes_extracted / (1024**2):.2f} MB")
            print(f"Manifest: {self.output_dir / 'manifest.json'}")

    def generate_manifest(self):
        """Gera manifest.json com todos os assets extraídos"""
        header_dict = None
        if self.header:
            header_dict = asdict(self.header)
            # Converter bytes para hex string
            for key, value in header_dict.items():
                if isinstance(value, bytes):
                    header_dict[key] = value.hex()
        
        manifest = {
            'source_file': str(self.dat_path),
            'source_size': self.dat_path.stat().st_size,
            'source_sha256': self.compute_file_sha256(self.dat_path),
            'extraction_date': datetime.now().isoformat(),
            'header': header_dict,
            'summary': {
                'total_streams': self.total_streams,
                'successful': self.successful_extractions,
                'failed': self.failed_extractions,
                'total_bytes_extracted': self.total_bytes_extracted
            },
            'assets': [asdict(a) for a in self.extracted_assets]
        }
        
        manifest_path = self.output_dir / 'manifest.json'
        with open(manifest_path, 'w', encoding='utf-8') as f:
            json.dump(manifest, f, indent=2, ensure_ascii=False)
        
        print(f"Manifest salvo em: {manifest_path}")

    def compute_file_sha256(self, path: Path) -> str:
        """Calcula SHA256 do arquivo (streaming para arquivos grandes)"""
        sha256 = hashlib.sha256()
        with open(path, 'rb') as f:
            for chunk in iter(lambda: f.read(1024*1024), b''):
                sha256.update(chunk)
        return sha256.hexdigest()


# ============================================================================
# ENTRY POINT
# ============================================================================

def main():
    import argparse
    
    parser = argparse.ArgumentParser(description='Clickteam Fusion .dat Extractor')
    parser.add_argument('dat_file', help='Caminho para o arquivo .dat')
    parser.add_argument('output_dir', help='Diretório de saída')
    parser.add_argument('--quick', action='store_true', help='Scan rápido (primeiros 100MB)')
    parser.add_argument('--resume', action='store_true', help='Retomar de manifest existente')
    
    args = parser.parse_args()
    
    if not os.path.exists(args.dat_file):
        print(f"Erro: Arquivo não encontrado: {args.dat_file}")
        sys.exit(1)
    
    extractor = ClickteamDatExtractor(args.dat_file, args.output_dir)
    
    if args.resume:
        # TODO: Implementar resume
        print("Resume não implementado ainda")
    
    extractor.run_extraction(full_scan=not args.quick)


if __name__ == '__main__':
    main()