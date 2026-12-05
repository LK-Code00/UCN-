#!/usr/bin/env python3
"""
Build Script Automatizado para UCN Plus Android Port
"""

import os
import sys
import subprocess
import argparse
import shutil
from pathlib import Path
from datetime import datetime

class APKBuilder:
    def __init__(self, project_dir: str):
        self.project_dir = Path(project_dir).resolve()
        self.build_dir = self.project_dir / "build"
        self.build_dir.mkdir(exist_ok=True)
        
    def run_cmd(self, cmd: list, cwd: Path = None, env: dict = None) -> subprocess.CompletedProcess:
        """Executa comando e retorna resultado"""
        print(f"🔧 Executando: {' '.join(cmd)}")
        result = subprocess.run(cmd, cwd=cwd or self.project_dir, 
                              capture_output=True, text=True, env=env)
        if result.stdout:
            print(result.stdout)
        if result.stderr:
            print(result.stderr, file=sys.stderr)
        if result.returncode != 0:
            raise RuntimeError(f"Comando falhou (exit {result.returncode}): {' '.join(cmd)}")
        return result

    def check_godot(self) -> str:
        """Verifica Godot disponível"""
        for cmd in ["godot4", "godot", "godot-mono"]:
            try:
                result = subprocess.run([cmd, "--version"], capture_output=True, text=True)
                if result.returncode == 0:
                    version = result.stdout.strip()
                    print(f"✅ Godot encontrado: {version} ({cmd})")
                    return cmd
            except FileNotFoundError:
                continue
        raise RuntimeError("Godot 4 não encontrado no PATH. Instale Godot 4.3+")

    def check_keystore(self, keystore_path: str, alias: str, storepass: str, keypass: str) -> bool:
        """Verifica se keystore existe e é válido"""
        if not Path(keystore_path).exists():
            return False
        
        try:
            result = subprocess.run([
                "keytool", "-list", "-keystore", keystore_path,
                "-storepass", storepass, "-alias", alias
            ], capture_output=True, text=True)
            return result.returncode == 0
        except:
            return False

    def generate_keystore(self, keystore_path: str, alias: str, storepass: str, keypass: str, 
                         dname: str = "CN=UCN Plus, OU=Game Port, O=UCN Plus, L=City, ST=State, C=BR") -> bool:
        """Gera keystore de release"""
        print(f"🔐 Gerando keystore: {keystore_path}")
        try:
            subprocess.run([
                "keytool", "-genkeypair", "-v",
                "-keystore", keystore_path,
                "-alias", alias,
                "-keyalg", "RSA",
                "-keysize", "2048",
                "-validity", "10000",
                "-storepass", storepass,
                "-keypass", keypass,
                "-dname", dname
            ], check=True, capture_output=True)
            print("✅ Keystore gerado com sucesso")
            return True
        except subprocess.CalledProcessError as e:
            print(f"❌ Erro ao gerar keystore: {e.stderr.decode()}")
            return False

    def export_android(self, godot_cmd: str, preset: str, output_path: Path) -> bool:
        """Exporta APK/AAB via Godot"""
        print(f"📦 Exportando {preset} para {output_path}")
        
        # Verificar se preset existe
        presets_file = self.project_dir / "export_presets.cfg"
        if not presets_file.exists():
            print("❌ export_presets.cfg não encontrado")
            return False
        
        cmd = [
            godot_cmd, "--headless",
            "--export-release", preset,
            str(output_path)
        ]
        
        try:
            result = self.run_cmd(cmd)
            if output_path.exists():
                size_mb = output_path.stat().st_size / (1024*1024)
                print(f"✅ Exportado: {output_path} ({size_mb:.1f} MB)")
                return True
            else:
                print(f"❌ Arquivo não gerado: {output_path}")
                return False
        except RuntimeError as e:
            print(f"❌ Falha no export: {e}")
            return False

    def sign_apk(self, apk_path: Path, keystore_path: str, alias: str, 
                 storepass: str, keypass: str) -> bool:
        """Assina APK com apksigner"""
        print(f"✍️ Assinando {apk_path.name}")
        
        signed_path = apk_path.with_suffix(".signed.apk")
        
        try:
            subprocess.run([
                "apksigner", "sign",
                "--ks", keystore_path,
                "--ks-key-alias", alias,
                "--ks-pass", f"pass:{storepass}",
                "--key-pass", f"pass:{keypass}",
                "--out", str(signed_path),
                str(apk_path)
            ], check=True, capture_output=True)
            
            # Verificar assinatura
            subprocess.run([
                "apksigner", "verify", "--print-certs", str(signed_path)
            ], check=True, capture_output=True)
            
            # Substituir original
            signed_path.replace(apk_path)
            print(f"✅ APK assinado: {apk_path}")
            return True
        except subprocess.CalledProcessError as e:
            print(f"❌ Erro ao assinar: {e.stderr.decode()}")
            return False

    def build_debug(self, godot_cmd: str) -> Path:
        """Build APK de debug"""
        output = self.build_dir / f"UCN_Plus_Debug_{datetime.now().strftime('%Y%m%d_%H%M%S')}.apk"
        if self.export_android(godot_cmd, "Android Debug", output):
            return output
        return None

    def build_release(self, godot_cmd: str, keystore_info: dict) -> tuple:
        """Build APK e AAB de release assinados"""
        timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
        apk_path = self.build_dir / f"UCN_Plus_Release_{timestamp}.apk"
        aab_path = self.build_dir / f"UCN_Plus_Release_{timestamp}.aab"
        
        results = {}
        
        # AAB (para Play Store)
        if self.export_android(godot_cmd, "Android Release", aab_path):
            results['aab'] = aab_path
        
        # APK (para sideload)
        if self.export_android(godot_cmd, "Android Release APK", apk_path):
            if keystore_info and self.sign_apk(apk_path, **keystore_info):
                results['apk'] = apk_path
        
        return results

    def verify_apk(self, apk_path: Path) -> dict:
        """Verifica APK gerado"""
        info = {
            "path": str(apk_path),
            "size_mb": apk_path.stat().st_size / (1024*1024),
            "exists": apk_path.exists()
        }
        
        if not info["exists"]:
            return info
        
        # Verificar com aapt2 se disponível
        try:
            result = subprocess.run([
                "aapt2", "dump", "badging", str(apk_path)
            ], capture_output=True, text=True, timeout=30)
            
            if result.returncode == 0:
                for line in result.stdout.split('\n'):
                    if line.startswith("package:"):
                        info["package"] = line.split("'")[1]
                    elif line.startswith("sdkVersion:"):
                        info["min_sdk"] = line.split("'")[1]
                    elif line.startswith("targetSdkVersion:"):
                        info["target_sdk"] = line.split("'")[1]
                    elif "native-code" in line:
                        info["abis"] = line.split("'")[1]
        except:
            pass
        
        return info

def main():
    parser = argparse.ArgumentParser(description="UCN Plus Android Build Script")
    parser.add_argument("--project", default=".", help="Diretório do projeto Godot")
    parser.add_argument("--debug", action="store_true", help="Build apenas debug")
    parser.add_argument("--release", action="store_true", help="Build release (requer keystore)")
    parser.add_argument("--sign", action="store_true", help="Assinar APK de release")
    parser.add_argument("--keystore", help="Caminho do keystore")
    parser.add_argument("--alias", default="UCNPlus", help="Alias do keystore")
    parser.add_argument("--storepass", help="Senha do keystore")
    parser.add_argument("--keypass", help="Senha da chave")
    parser.add_argument("--generate-keystore", action="store_true", help="Gerar novo keystore")
    parser.add_argument("--verify", action="store_true", help="Verificar APKs gerados")
    
    args = parser.parse_args()
    
    if not args.debug and not args.release:
        args.debug = True  # Default
    
    builder = APKBuilder(args.project)
    
    try:
        # Verificar Godot
        godot_cmd = builder.check_godot()
        
        # Configurar keystore para release
        keystore_info = None
        if args.release or args.sign:
            if args.generate_keystore:
                keystore_path = args.keystore or str(builder.project_dir / "keystore" / "release.keystore")
                storepass = args.storepass or "ucnplus2024"
                keypass = args.keypass or storepass
                alias = args.alias
                
                Path(keystore_path).parent.mkdir(parents=True, exist_ok=True)
                builder.generate_keystore(keystore_path, alias, storepass, keypass)
                keystore_info = {
                    "keystore_path": keystore_path,
                    "alias": alias,
                    "storepass": storepass,
                    "keypass": keypass
                }
            elif args.keystore:
                keystore_info = {
                    "keystore_path": args.keystore,
                    "alias": args.alias,
                    "storepass": args.storepass,
                    "keypass": args.keypass or args.storepass
                }
            else:
                print("⚠️ Release requer --keystore ou --generate-keystore")
                args.release = False
                args.sign = False
        
        results = {}
        
        # Build Debug
        if args.debug:
            print("\n" + "="*50)
            print("🔨 BUILD DEBUG")
            print("="*50)
            debug_apk = builder.build_debug(godot_cmd)
            if debug_apk:
                results['debug'] = builder.verify_apk(debug_apk)
        
        # Build Release
        if args.release:
            print("\n" + "="*50)
            print("🚀 BUILD RELEASE")
            print("="*50)
            release_results = builder.build_release(godot_cmd, keystore_info)
            for key, path in release_results.items():
                results[key] = builder.verify_apk(path)
        
        # Relatório final
        print("\n" + "="*50)
        print("📋 RELATÓRIO DE BUILD")
        print("="*50)
        for key, info in results.items():
            print(f"\n{key.upper()}:")
            for k, v in info.items():
                print(f"  {k}: {v}")
        
        if args.verify:
            print("\n✅ Verificação concluída")
        
        print(f"\n📁 Artefatos em: {builder.build_dir}")
        
    except Exception as e:
        print(f"\n❌ ERRO: {e}", file=sys.stderr)
        sys.exit(1)

if __name__ == "__main__":
    main()