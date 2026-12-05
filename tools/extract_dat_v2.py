#!/usr/bin/env python3
"""
Clickteam Fusion .dat (PAMU format) Extractor v2
Versão melhorada que separa assets concatenados dentro de streams zlib
"""

import os
import sys
import struct
import zlib
import json
import hashlib
from pathlib import Path
from typing import BinaryIO, Generator, Optional, List, Dict, Any, Tuple
from dataclasses import dataclass, asdict
from datetime import datetime

# ============================================================================
# ASSINATURAS DE ARQUIVOS CONHECIDAS
# ============================================================================

FILE_SIGNATURES = [
    # Imagens
    (b'\x89PNG\r\n\x1a\n', 'png', 'image'),
    (b'\xff\xd8\xff', 'jpg', 'image'),
    (b'BM', 'bmp', 'image'),
    (b'GIF87a', 'gif', 'image'),
    (b'GIF89a', 'gif', 'image'),
    
    # Áudio
    (b'RIFF', 'wav', 'audio'),  # Verificar WAVE depois
    (b'OggS', 'ogg', 'audio'),
    (b'ID3', 'mp3', 'audio'),
    (b'\xff\xfb', 'mp3', 'audio'),
    (b'\xff\xf3', 'mp3', 'audio'),
    (b'\xff\xf2', 'mp3', 'audio'),
    (b'fLaC', 'flac', 'audio'),
    
    # Outros
    (b'PK\x03\x04', 'zip', 'archive'),
    (b'%PDF', 'pdf', 'document'),
]

# Para RIFF, verificar se é WAVE
def is_wav(data: bytes) -> bool:
    return len(data) >= 12 and data[:4] == b'RIFF' and data[8:12] == b'WAVE'

# ============================================================================
# ESTRUTURAS DE DADOS
# ============================================================================

@dataclass
class DatHeader:
    magic: str
    file_id: int
    unk1: int
    unk2: int
    num_chunks: int
    padding: str
    pamu_marker: str
    runtime_version: int
    unk3: int
    num_entries: int
    first_data_offset: int
    size1: int
    size2: int
    size3: int
    unk4: int

@dataclass
class ExtractedAsset:
    index: int
    stream_index: int
    offset_in_stream: int
    name: str
    type: str  # image, audio, font, text, data, unknown
    extension: str
    offset: int
    compressed_size: int
    decompressed_size: int
    sha256: str
    output_path: str
    metadata: Dict[str, Any]

# ============================================================================
# EXTRATOR MELHORADO
# ============================================================================

class ClickteamDatExtractorV2:
    def __init__(self, dat_path: str, output_dir: str):
        self.dat_path = Path(dat_path)
        self.output_dir = Path(output_dir)
        self.output_dir.mkdir(parents=True, exist_ok=True)
        
        self.header: Optional[DatHeader] = None
        self.extracted_assets: List[ExtractedAsset] = []
        
        # Stats
        self.total_streams = 0
        self.total_assets_extracted = 0
        self.total_bytes_extracted = 0

    def read_header(self, f: BinaryIO) -> DatHeader:
        f.seek(0)
        
        magic = f.read(4)
        if magic != b'wwww':
            raise ValueError(f"Magic inválido: {magic!r}")
        
        file_id = struct.unpack('<I', f.read(4))[0]
        unk1 = struct.unpack('<I', f.read(4))[0]
        unk2 = struct.unpack('<I', f.read(4))[0]
        num_chunks = struct.unpack('<I', f.read(4))[0]
        padding = f.read(12)
        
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
            magic=magic.hex(), file_id=file_id, unk1=unk1, unk2=unk2,
            num_chunks=num_chunks, padding=padding.hex(), pamu_marker=pamu.hex(),
            runtime_version=runtime_version, unk3=unk3, num_entries=num_entries,
            first_data_offset=first_data_offset, size1=size1, size2=size2,
            size3=size3, unk4=unk4
        )

    def find_zlib_streams(self, f: BinaryIO, start_offset: int, max_scan: int) -> List[int]:
        f.seek(start_offset)
        data = f.read(max_scan)
        
        streams = []
        for i in range(len(data) - 1):
            if data[i] == 0x78 and data[i+1] in (0x9c, 0xda, 0x01, 0x5e, 0x2e):
                streams.append(start_offset + i)
        return streams

    def try_decompress_at(self, f: BinaryIO, offset: int, max_read: int = 10*1024*1024) -> Optional[bytes]:
        f.seek(offset)
        compressed = f.read(max_read)
        
        if len(compressed) < 2:
            return None
        if compressed[0] != 0x78 or compressed[1] not in (0x9c, 0xda, 0x01, 0x5e, 0x2e):
            return None
        
        try:
            return zlib.decompress(compressed)
        except zlib.error:
            try:
                return zlib.decompress(compressed, -zlib.MAX_WBITS)
            except zlib.error:
                pass
        except Exception:
            pass
        return None

    def scan_all_streams(self, f: BinaryIO, limit_mb: int = 100) -> List[Dict]:
        """Escaneia streams zlib válidos"""
        print(f"Escaneando até {limit_mb}MB do arquivo...")
        file_size = self.dat_path.stat().st_size
        scan_limit = min(file_size, limit_mb * 1024 * 1024)
        
        chunk_size = 1024 * 1024
        streams = []
        
        for chunk_start in range(0, scan_limit, chunk_size):
            f.seek(chunk_start)
            chunk = f.read(min(chunk_size, scan_limit - chunk_start))
            
            for i in range(len(chunk) - 1):
                if chunk[i] == 0x78 and chunk[i+1] in (0x9c, 0xda, 0x01, 0x5e, 0x2e):
                    abs_offset = chunk_start + i
                    decomp = self.try_decompress_at(f, abs_offset)
                    if decomp and len(decomp) > 4:
                        streams.append({
                            'offset': abs_offset,
                            'decompressed_size': len(decomp),
                            'data': decomp
                        })
            
            if chunk_start % (50 * 1024 * 1024) == 0 and chunk_start > 0:
                pct = (chunk_start / scan_limit) * 100
                print(f"  Progresso: {pct:.1f}% ({len(streams)} streams)")
        
        print(f"Total de streams zlib válidos: {len(streams)}")
        return streams

    def find_assets_in_data(self, data: bytes) -> List[Tuple[int, str, str, int]]:
        """
        Encontra todos os assets em um blob de dados descomprimido.
        Retorna lista de (offset, tipo, extensão, tamanho_estimado)
        """
        assets = []
        search_pos = 0
        
        while search_pos < len(data) - 4:
            found = False
            
            for sig, ext, ftype in FILE_SIGNATURES:
                pos = data.find(sig, search_pos)
                if pos != -1 and pos == search_pos:
                    # Encontrado no início da busca
                    size = self._estimate_asset_size(data, pos, ext)
                    assets.append((pos, ftype, ext, size))
                    search_pos = pos + max(len(sig), 4)
                    found = True
                    break
            
            if not found:
                # Avançar 1 byte
                search_pos += 1
        
        return assets

    def _estimate_asset_size(self, data: bytes, offset: int, ext: str) -> int:
        """Estima o tamanho do asset baseado na extensão"""
        remaining = len(data) - offset
        
        if ext == 'png':
            # PNG tem chunk IEND no final
            iend = data.find(b'IEND\xaeB`\x82', offset)
            if iend != -1:
                return iend - offset + 8
        elif ext == 'jpg':
            # JPEG termina com FF D9
            eoi = data.find(b'\xff\xd9', offset + 2)
            if eoi != -1:
                return eoi - offset + 2
        elif ext == 'wav':
            # RIFF: tamanho no offset 4-7
            if offset + 8 <= len(data):
                riff_size = struct.unpack('<I', data[offset+4:offset+8])[0]
                return 8 + riff_size
        elif ext == 'ogg':
            # OGG: procurar próximo OggS ou fim
            next_oggs = data.find(b'OggS', offset + 4)
            if next_oggs != -1:
                return next_oggs - offset
        elif ext == 'mp3':
            # MP3: procurar próximo frame sync ou assinatura conhecida
            # Heurística: próxima assinatura conhecida
            for sig, _, _ in FILE_SIGNATURES:
                pos = data.find(sig, offset + 10)
                if pos != -1:
                    return pos - offset
        elif ext == 'bmp':
            if offset + 6 <= len(data):
                bmp_size = struct.unpack('<I', data[offset+2:offset+6])[0]
                return bmp_size
        
        # Fallback: 64KB ou até próxima assinatura
        for sig, _, _ in FILE_SIGNATURES:
            pos = data.find(sig, offset + 100)
            if pos != -1:
                return min(pos - offset, 64 * 1024)
        
        return min(remaining, 64 * 1024)

    def extract_assets_from_stream(self, stream_data: bytes, stream_index: int, stream_offset: int) -> List[ExtractedAsset]:
        """Extrai assets individuais de um stream descomprimido"""
        assets = []
        found_assets = self.find_assets_in_data(stream_data)
        
        if not found_assets:
            # Stream sem assinaturas conhecidas - salvar como dados brutos
            if len(stream_data) > 4:
                asset = self._save_raw_asset(stream_data, stream_index, 0, stream_offset, "unknown", "bin")
                assets.append(asset)
            return assets
        
        for i, (offset, ftype, ext, est_size) in enumerate(found_assets):
            # Extrair o asset
            asset_data = stream_data[offset:offset+est_size]
            
            # Validar se parece correto
            if not self._validate_asset(asset_data, ext):
                continue
            
            asset = self._save_raw_asset(asset_data, stream_index, offset, stream_offset, ftype, ext)
            assets.append(asset)
        
        return assets

    def _validate_asset(self, data: bytes, ext: str) -> bool:
        """Validação básica do asset extraído"""
        if len(data) < 4:
            return False
        
        if ext == 'png':
            return data.startswith(b'\x89PNG\r\n\x1a\n') and b'IEND' in data
        elif ext == 'jpg':
            return data.startswith(b'\xff\xd8\xff') and data.endswith(b'\xff\xd9')
        elif ext == 'wav':
            return is_wav(data)
        elif ext == 'ogg':
            return data.startswith(b'OggS')
        elif ext == 'mp3':
            return data[0] == 0xff and (data[1] & 0xe0) == 0xe0
        elif ext == 'bmp':
            return data.startswith(b'BM')
        elif ext == 'gif':
            return data.startswith(b'GIF8')
        
        return True

    def _save_raw_asset(self, data: bytes, stream_index: int, offset_in_stream: int, 
                        stream_offset: int, ftype: str, ext: str) -> ExtractedAsset:
        sha256 = hashlib.sha256(data).hexdigest()[:16]
        
        type_prefix = {
            'image': 'sprite',
            'audio': 'sound',
            'font': 'font',
            'text': 'string',
            'data': 'data',
            'unknown': 'asset'
        }.get(ftype, 'asset')
        
        filename = f"{type_prefix}_s{stream_index:04d}_o{offset_in_stream:06d}_{sha256}.{ext}"
        
        subdir = self.output_dir / ftype
        subdir.mkdir(exist_ok=True)
        output_path = subdir / filename
        
        with open(output_path, 'wb') as f:
            f.write(data)
        
        asset = ExtractedAsset(
            index=len(self.extracted_assets),
            stream_index=stream_index,
            offset_in_stream=offset_in_stream,
            name=filename,
            type=ftype,
            extension=ext,
            offset=stream_offset,
            compressed_size=0,
            decompressed_size=len(data),
            sha256=sha256,
            output_path=str(output_path.relative_to(self.output_dir)),
            metadata={
                'extraction_time': datetime.now().isoformat(),
                'first_bytes': data[:32].hex() if len(data) >= 32 else data.hex()
            }
        )
        
        self.extracted_assets.append(asset)
        self.total_assets_extracted += 1
        self.total_bytes_extracted += len(data)
        
        return asset

    def try_extract_utf16le_strings(self, data: bytes, stream_index: int, stream_offset: int) -> List[ExtractedAsset]:
        """Tenta extrair strings UTF-16LE de dados que parecem texto"""
        assets = []
        
        # Procurar por sequências de UTF-16LE (bytes pares com ASCII, ímpares com 0x00)
        text_regions = []
        in_text = False
        start = 0
        
        for i in range(0, len(data) - 1, 2):
            b1, b2 = data[i], data[i+1]
            is_ascii = (b1 >= 32 and b1 < 127) or b1 in (9, 10, 13)
            is_null = b2 == 0
            
            if is_ascii and is_null:
                if not in_text:
                    in_text = True
                    start = i
            else:
                if in_text and i - start > 10:  # Mínimo 5 chars
                    text_regions.append((start, i))
                in_text = False
        
        if in_text and len(data) - start > 10:
            text_regions.append((start, len(data)))
        
        for start, end in text_regions:
            text_data = data[start:end]
            try:
                text = text_data.decode('utf-16le')
                if len(text) > 5 and any(c.isalpha() for c in text):
                    asset = self._save_raw_asset(
                        text_data, stream_index, start, stream_offset, "text", "utf16le"
                    )
                    asset.metadata['text_preview'] = text[:100]
                    assets.append(asset)
            except:
                pass
        
        return assets

    def run_extraction(self, limit_mb: int = 100):
        print(f"=== Clickteam Fusion .dat Extractor v2 ===")
        print(f"Arquivo: {self.dat_path}")
        print(f"Saída: {self.output_dir}")
        print(f"Tamanho: {self.dat_path.stat().st_size / (1024**3):.2f} GB")
        print(f"Limite de scan: {limit_mb} MB")
        print()
        
        with open(self.dat_path, 'rb') as f:
            # 1. Header
            print("1. Lendo header PAMU...")
            self.header = self.read_header(f)
            print(f"   Runtime Version: {self.header.runtime_version}")
            print(f"   Entradas TOC: {self.header.num_entries}")
            
            # 2. Scan streams
            print("\n2. Escaneando streams zlib...")
            streams = self.scan_all_streams(f, limit_mb)
            self.total_streams = len(streams)
            
            # 3. Extrair assets de cada stream
            print("\n3. Extraindo assets dos streams...")
            for i, stream in enumerate(streams):
                assets = self.extract_assets_from_stream(
                    stream['data'], i, stream['offset']
                )
                
                # Tentar extrair strings UTF-16LE do que sobrou
                # (dados que não foram reconhecidos como assets binários)
                # TODO: implementar se necessário
                
                if (i + 1) % 100 == 0:
                    print(f"   [{i+1}/{self.total_streams}] {self.total_assets_extracted} assets extraídos")
            
            # 4. Manifest
            print("\n4. Gerando manifest...")
            self.generate_manifest()
            
            # 5. Resumo
            print("\n=== EXTRAÇÃO CONCLUÍDA ===")
            print(f"Streams processados: {self.total_streams}")
            print(f"Assets individuais extraídos: {self.total_assets_extracted}")
            print(f"Bytes extraídos: {self.total_bytes_extracted / (1024**2):.2f} MB")
            print(f"Manifest: {self.output_dir / 'manifest.json'}")

    def generate_manifest(self):
        header_dict = None
        if self.header:
            header_dict = asdict(self.header)
        
        manifest = {
            'source_file': str(self.dat_path),
            'source_size': self.dat_path.stat().st_size,
            'source_sha256': self.compute_file_sha256(self.dat_path),
            'extraction_date': datetime.now().isoformat(),
            'header': header_dict,
            'summary': {
                'total_streams': self.total_streams,
                'total_assets': self.total_assets_extracted,
                'total_bytes_extracted': self.total_bytes_extracted
            },
            'assets': [asdict(a) for a in self.extracted_assets]
        }
        
        manifest_path = self.output_dir / 'manifest.json'
        with open(manifest_path, 'w', encoding='utf-8') as f:
            json.dump(manifest, f, indent=2, ensure_ascii=False)
        
        print(f"Manifest salvo em: {manifest_path}")

    def compute_file_sha256(self, path: Path) -> str:
        sha256 = hashlib.sha256()
        with open(path, 'rb') as f:
            for chunk in iter(lambda: f.read(1024*1024), b''):
                sha256.update(chunk)
        return sha256.hexdigest()


def main():
    import argparse
    parser = argparse.ArgumentParser(description='Clickteam Fusion .dat Extractor v2')
    parser.add_argument('dat_file', help='Caminho para o arquivo .dat')
    parser.add_argument('output_dir', help='Diretório de saída')
    parser.add_argument('--limit-mb', type=int, default=100, help='Limite de scan em MB')
    args = parser.parse_args()
    
    if not os.path.exists(args.dat_file):
        print(f"Erro: Arquivo não encontrado: {args.dat_file}")
        sys.exit(1)
    
    extractor = ClickteamDatExtractorV2(args.dat_file, args.output_dir)
    extractor.run_extraction(limit_mb=args.limit_mb)


if __name__ == '__main__':
    main()