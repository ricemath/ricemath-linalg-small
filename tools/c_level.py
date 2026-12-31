"""Tell if this processor can run code built for an x86-64 level.

Usage: c_level.py LEVEL. Exit 0 when the processor can run LEVEL, else 1.
LEVEL is baseline, x86-64-v3 or x86-64-v4. Linux reads the flags of the
processor; Windows asks the system about AVX2 and AVX-512.
"""

import sys

NEED = {
    "x86-64-v3": ("avx2", "bmi2", "fma", "movbe"),
    "x86-64-v4": ("avx512f", "avx512bw", "avx512cd", "avx512dq", "avx512vl"),
}


def flags_linux():
    with open("/proc/cpuinfo", encoding="utf-8") as handle:
        for line in handle:
            if line.startswith("flags"):
                return set(line.split(":", 1)[1].split())
    return set()


def can_run(level):
    if level == "baseline":
        return True
    if level not in NEED:
        raise SystemExit(f"unknown level {level}")
    if sys.platform == "win32":
        import ctypes

        check = ctypes.windll.kernel32.IsProcessorFeaturePresent
        ok = bool(check(40))  # PF_AVX2_INSTRUCTIONS_AVAILABLE
        if level == "x86-64-v4":
            ok = ok and bool(check(41))  # PF_AVX512F_INSTRUCTIONS_AVAILABLE
        return ok
    have = flags_linux()
    return all(name in have for name in NEED[level])


if __name__ == "__main__":
    sys.exit(0 if can_run(sys.argv[1]) else 1)
