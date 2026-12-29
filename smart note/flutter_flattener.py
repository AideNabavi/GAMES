
import re
from pathlib import Path

# فایل اصلی پروژه
ENTRY_FILE = Path("lib/main.dart")

# فایل خروجی
OUTPUT_FILE = Path("lib/flattened_game.dart")

visited = set()


def flatten(file_path):
    file_path = file_path.resolve()

    if file_path in visited:
        return ""

    visited.add(file_path)

    if not file_path.exists():
        raise FileNotFoundError(f"File not found: {file_path}")

    code = file_path.read_text(encoding="utf-8")

    # پیدا کردن دستورهای part
    pattern = r"^\s*part\s+['\"]([^'\"]+)['\"]\s*;\s*$"

    parts = re.findall(pattern, code, re.MULTILINE)

    # حذف دستورهای part و part of
    code = re.sub(pattern, "", code, flags=re.MULTILINE)
    code = re.sub(
        r"^\s*part\s+of\s+.*?;\s*$",
        "",
        code,
        flags=re.MULTILINE
    )

    result = ""

    for part in parts:
        part_path = file_path.parent / part

        result += f"\n// ===== FILE: {part} =====\n"
        result += flatten(part_path)

    result += f"\n// ===== FILE: {file_path.name} =====\n"
    result += code

    return result


try:
    print("Flattening started...")

    final_code = flatten(ENTRY_FILE)

    OUTPUT_FILE.write_text(final_code, encoding="utf-8")

    print("Flattening completed!")
    print(f"Files merged: {len(visited)}")
    print(f"Output: {OUTPUT_FILE}")

except Exception as error:
    print(f"Error: {error}")
