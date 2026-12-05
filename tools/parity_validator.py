#!/usr/bin/env python3
"""
Parity Validator - Compara comportamento PC vs Android
Para validar fidelidade do port do UCN Plus
"""

import json
import time
import statistics
from dataclasses import dataclass
from typing import Dict, List, Optional
from pathlib import Path

@dataclass
class ParityMetric:
    name: str
    pc_value: float
    android_value: float
    unit: str
    tolerance_pct: float
    passed: bool
    notes: str = ""

class ParityValidator:
    def __init__(self, pc_log_path: str, android_log_path: str):
        self.pc_log_path = Path(pc_log_path)
        self.android_log_path = Path(android_log_path)
        self.metrics: List[ParityMetric] = []
    
    def add_metric(self, name: str, pc_val: float, android_val: float, 
                   unit: str = "", tolerance: float = 5.0, notes: str = "") -> None:
        """Adiciona métrica de paridade"""
        if pc_val == 0:
            passed = android_val == 0
            diff_pct = 0 if passed else 100
        else:
            diff_pct = abs(android_val - pc_val) / abs(pc_val) * 100
            passed = diff_pct <= tolerance
        
        metric = ParityMetric(
            name=name,
            pc_value=pc_val,
            android_value=android_val,
            unit=unit,
            tolerance_pct=tolerance,
            passed=passed,
            notes=notes
        )
        self.metrics.append(metric)
        
        status = "✅ PASS" if passed else "❌ FAIL"
        print(f"  {status} | {name}: PC={pc_val:.3f} Android={android_val:.3f} {unit} (diff: {diff_pct:.1f}%, tol: {tolerance}%)")
        if notes:
            print(f"    Notes: {notes}")

    def validate_power_system(self, pc_data: dict, android_data: dict) -> None:
        """Valida sistema de energia"""
        self.add_metric(
            "Base Power Drain/sec",
            pc_data.get("base_drain_per_sec", 0.5),
            android_data.get("base_drain_per_sec", 0.5),
            "%/sec", 2.0
        )
        self.add_metric(
            "Door Power Drain/sec",
            pc_data.get("door_drain_per_sec", 5.0),
            android_data.get("door_drain_per_sec", 5.0),
            "%/sec", 2.0
        )
        self.add_metric(
            "Light Power Drain/sec",
            pc_data.get("light_drain_per_sec", 3.0),
            android_data.get("light_drain_per_sec", 3.0),
            "%/sec", 2.0
        )
        self.add_metric(
            "Monitor Power Drain/sec",
            pc_data.get("monitor_drain_per_sec", 2.0),
            android_data.get("monitor_drain_per_sec", 2.0),
            "%/sec", 2.0
        )
        self.add_metric(
            "Night Duration (6 hours)",
            pc_data.get("night_duration_sec", 516),
            android_data.get("night_duration_sec", 516),
            "sec", 1.0
        )

    def validate_animatronic(self, char_id: str, pc_data: dict, android_data: dict) -> None:
        """Valida comportamento de um animatrônico"""
        prefix = f"{char_id}"
        
        # Timing de primeira movimentação
        self.add_metric(
            f"{prefix} First Move Time",
            pc_data.get("first_move_time", 0),
            android_data.get("first_move_time", 0),
            "sec", 10.0
        )
        
        # Intervalo médio entre movimentos
        self.add_metric(
            f"{prefix} Avg Move Interval",
            pc_data.get("avg_move_interval", 0),
            android_data.get("avg_move_interval", 0),
            "sec", 15.0
        )
        
        # Câmeras visitadas (sequência)
        pc_cams = pc_data.get("camera_sequence", [])
        android_cams = android_data.get("camera_sequence", [])
        if pc_cams and android_cams:
            match = sum(1 for a, b in zip(pc_cams, android_cams) if a == b)
            similarity = match / max(len(pc_cams), len(android_cams)) * 100
            self.add_metric(
                f"{prefix} Camera Path Similarity",
                100.0,
                similarity,
                "%", 10.0
            )
        
        # Taxa de ataque na porta
        self.add_metric(
            f"{prefix} Door Attack Rate",
            pc_data.get("door_attack_rate", 0),
            android_data.get("door_attack_rate", 0),
            "/hour", 20.0
        )
        
        # Taxa de ataque no duto
        self.add_metric(
            f"{prefix} Duct Attack Rate",
            pc_data.get("duct_attack_rate", 0),
            android_data.get("duct_attack_rate", 0),
            "/hour", 20.0
        )
        
        # Jumpscare timing
        self.add_metric(
            f"{prefix} Jumpscare Duration",
            pc_data.get("jumpscare_duration", 0),
            android_data.get("jumpscare_duration", 0),
            "sec", 5.0
        )

    def validate_audio(self, pc_data: dict, android_data: dict) -> None:
        """Valida sistema de áudio"""
        self.add_metric(
            "Music Crossfade Time",
            pc_data.get("music_crossfade_sec", 1.5),
            android_data.get("music_crossfade_sec", 1.5),
            "sec", 10.0
        )
        self.add_metric(
            "SFX Latency",
            pc_data.get("sfx_latency_ms", 20),
            android_data.get("sfx_latency_ms", 20),
            "ms", 50.0
        )
        self.add_metric(
            "Jumpscare Volume Duck",
            pc_data.get("jumpscare_duck_db", -40),
            android_data.get("jumpscare_duck_db", -40),
            "dB", 10.0
        )

    def validate_input(self, pc_data: dict, android_data: dict) -> None:
        """Valida latência de input"""
        self.add_metric(
            "Touch Response Time",
            pc_data.get("click_latency_ms", 10),
            android_data.get("touch_latency_ms", 16),
            "ms", 100.0  # Touch tem latência natural maior
        )
        self.add_metric(
            "Gamepad Response Time",
            pc_data.get("gamepad_latency_ms", 8),
            android_data.get("gamepad_latency_ms", 12),
            "ms", 50.0
        )

    def validate_performance(self, pc_data: dict, android_data: dict) -> None:
        """Valida performance"""
        self.add_metric(
            "Avg Frame Time (Mid)",
            pc_data.get("avg_frame_ms", 16.67),
            android_data.get("avg_frame_ms", 16.67),
            "ms", 10.0
        )
        self.add_metric(
            "P99 Frame Time (Mid)",
            pc_data.get("p99_frame_ms", 16.67),
            android_data.get("p99_frame_ms", 25.0),
            "ms", 20.0
        )
        self.add_metric(
            "Memory Usage",
            pc_data.get("memory_mb", 200),
            android_data.get("memory_mb", 180),
            "MB", 20.0
        )
        self.add_metric(
            "APK Size",
            pc_data.get("exe_size_mb", 1),
            android_data.get("apk_size_mb", 80),
            "MB", 50.0  # Diferentes plataformas
        )

    def generate_report(self) -> dict:
        """Gera relatório final"""
        total = len(self.metrics)
        passed = sum(1 for m in self.metrics if m.passed)
        failed = total - passed
        pass_rate = passed / total * 100 if total > 0 else 0
        
        # Categorizar falhas
        critical_failures = [m for m in self.metrics if not m.passed and m.tolerance_pct <= 5.0]
        minor_failures = [m for m in self.metrics if not m.passed and m.tolerance_pct > 5.0]
        
        report = {
            "summary": {
                "total_metrics": total,
                "passed": passed,
                "failed": failed,
                "pass_rate_pct": round(pass_rate, 1),
                "critical_failures": len(critical_failures),
                "minor_failures": len(minor_failures)
            },
            "metrics": [
                {
                    "name": m.name,
                    "pc_value": m.pc_value,
                    "android_value": m.android_value,
                    "unit": m.unit,
                    "diff_pct": round(abs(m.android_value - m.pc_value) / abs(m.pc_value) * 100, 1) if m.pc_value != 0 else 0,
                    "tolerance_pct": m.tolerance_pct,
                    "passed": m.passed,
                    "notes": m.notes
                }
                for m in self.metrics
            ],
            "critical_failures": [m.name for m in critical_failures],
            "recommendations": self._generate_recommendations()
        }
        
        return report

    def _generate_recommendations(self) -> List[str]:
        recs = []
        failed = [m for m in self.metrics if not m.passed]
        
        if not failed:
            recs.append("✅ Todas as métricas passaram! Port pronto para release.")
            return recs
        
        # Agrupar por sistema
        systems = {}
        for m in failed:
            sys_name = m.name.split()[0] if m.name else "Unknown"
            if sys_name not in systems:
                systems[sys_name] = []
            systems[sys_name].append(m)
        
        for sys_name, metrics in systems.items():
            avg_diff = statistics.mean(abs(m.android_value - m.pc_value) / abs(m.pc_value) * 100 
                                      for m in metrics if m.pc_value != 0)
            recs.append(f"⚠️ {sys_name}: {len(metrics)} métricas falharam (diff médio: {avg_diff:.1f}%)")
        
        recs.append("\n📋 Próximos passos:")
        recs.append("1. Investigar falhas críticas (tolerância ≤ 5%)")
        recs.append("2. Ajustar timings de IA para match PC")
        recs.append("3. Otimizar performance se P99 frame time alto")
        recs.append("4. Validar áudio ducking em jumpscares")
        
        return recs

    def save_report(self, output_path: str) -> None:
        report = self.generate_report()
        with open(output_path, 'w', encoding='utf-8') as f:
            json.dump(report, f, indent=2, ensure_ascii=False)
        print(f"\n📊 Relatório salvo em: {output_path}")

    def print_summary(self) -> None:
        report = self.generate_report()
        s = report["summary"]
        print(f"\n{'='*60}")
        print(f"📊 PARITY VALIDATION REPORT")
        print(f"{'='*60}")
        print(f"Total Metrics: {s['total_metrics']}")
        print(f"Passed: {s['passed']} ({s['pass_rate_pct']}%)")
        print(f"Failed: {s['failed']}")
        print(f"  Critical: {s['critical_failures']}")
        print(f"  Minor: {s['minor_failures']}")
        print(f"{'='*60}")
        
        for rec in report["recommendations"]:
            print(rec)


def create_sample_pc_data() -> dict:
    """Dados de exemplo do PC (substituir por dados reais)"""
    return {
        "base_drain_per_sec": 0.5,
        "door_drain_per_sec": 5.0,
        "light_drain_per_sec": 3.0,
        "monitor_drain_per_sec": 2.0,
        "night_duration_sec": 516,
        "freddy": {
            "first_move_time": 45.0,
            "avg_move_interval": 12.0,
            "camera_sequence": ["cam_1", "cam_2", "cam_4", "cam_5", "door_left"],
            "door_attack_rate": 3.5,
            "duct_attack_rate": 0.0,
            "jumpscare_duration": 2.5
        },
        "foxy": {
            "first_move_time": 30.0,
            "avg_move_interval": 8.0,
            "camera_sequence": ["cam_3", "cam_4", "cam_5", "door_left"],
            "door_attack_rate": 5.0,
            "duct_attack_rate": 0.0,
            "jumpscare_duration": 2.0
        },
        "music_crossfade_sec": 1.5,
        "sfx_latency_ms": 15,
        "jumpscare_duck_db": -40,
        "click_latency_ms": 10,
        "gamepad_latency_ms": 8,
        "avg_frame_ms": 16.67,
        "p99_frame_ms": 18.0,
        "memory_mb": 180,
        "exe_size_mb": 1
    }

def create_sample_android_data() -> dict:
    """Dados de exemplo do Android (substituir por dados reais)"""
    return {
        "base_drain_per_sec": 0.5,
        "door_drain_per_sec": 5.0,
        "light_drain_per_sec": 3.0,
        "monitor_drain_per_sec": 2.0,
        "night_duration_sec": 516,
        "freddy": {
            "first_move_time": 44.5,
            "avg_move_interval": 12.2,
            "camera_sequence": ["cam_1", "cam_2", "cam_4", "cam_5", "door_left"],
            "door_attack_rate": 3.6,
            "duct_attack_rate": 0.0,
            "jumpscare_duration": 2.48
        },
        "foxy": {
            "first_move_time": 31.0,
            "avg_move_interval": 7.8,
            "camera_sequence": ["cam_3", "cam_4", "cam_5", "door_left"],
            "door_attack_rate": 4.9,
            "duct_attack_rate": 0.0,
            "jumpscare_duration": 2.02
        },
        "music_crossfade_sec": 1.52,
        "sfx_latency_ms": 18,
        "jumpscare_duck_db": -39,
        "touch_latency_ms": 16,
        "gamepad_latency_ms": 12,
        "avg_frame_ms": 16.8,
        "p99_frame_ms": 22.0,
        "memory_mb": 175,
        "apk_size_mb": 85
    }


def main():
    import argparse
    parser = argparse.ArgumentParser(description="Parity Validator for UCN Plus Port")
    parser.add_argument("--pc-log", help="Path to PC gameplay log JSON")
    parser.add_argument("--android-log", help="Path to Android gameplay log JSON")
    parser.add_argument("--output", default="parity_report.json", help="Output report path")
    parser.add_argument("--demo", action="store_true", help="Run with sample data")
    args = parser.parse_args()
    
    if args.demo:
        pc_data = create_sample_pc_data()
        android_data = create_sample_android_data()
    else:
        # TODO: Parse real log files
        pc_data = create_sample_pc_data()
        android_data = create_sample_android_data()
    
    validator = ParityValidator("", "")
    
    print("🔍 Validando paridade PC vs Android...\n")
    
    # Power System
    print("⚡ Power System:")
    validator.validate_power_system(pc_data, android_data)
    
    # Animatrônicos
    print("\n🤖 Animatrônicos:")
    for char_id in ["freddy", "foxy"]:
        validator.validate_animatronic(char_id, pc_data.get(char_id, {}), android_data.get(char_id, {}))
    
    # Audio
    print("\n🔊 Audio:")
    validator.validate_audio(pc_data, android_data)
    
    # Input
    print("\n🎮 Input:")
    validator.validate_input(pc_data, android_data)
    
    # Performance
    print("\n⚡ Performance:")
    validator.validate_performance(pc_data, android_data)
    
    # Relatório
    validator.print_summary()
    validator.save_report(args.output)


if __name__ == "__main__":
    main()