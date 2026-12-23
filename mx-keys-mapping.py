"""Restore the two MX Keys Mini mappings without replacing unrelated keys."""

import json
import re
import subprocess


HIDUTIL = "/usr/bin/hidutil"
# MX Keys Mini over Bluetooth and Logi Bolt's USB keyboard interface.
MATCHES = [
    json.dumps({"VendorID": 1133, "ProductID": product, "PrimaryUsagePage": 1, "PrimaryUsage": 6})
    for product in (45929, 50504)
]
SOURCE = "HIDKeyboardModifierMappingSrc"
DESTINATION = "HIDKeyboardModifierMappingDst"
CAPS_LOCK = 0x700000039
RIGHT_COMMAND = 0x7000000E7
RIGHT_CONTROL = 0x7000000E4
F18 = 0x70000006D
F20 = 0x70000006F


def current_mapping(match):
    output = subprocess.check_output(
        [HIDUTIL, "property", "--matching", match, "--get", "UserKeyMapping"],
        text=True,
    )
    rows = re.findall(r"(?m)^\s*[0-9a-fA-F]+\s+UserKeyMapping\s+(\(.*)", output, re.S)
    if not rows:
        return None
    table = rows[0].strip()
    if table in ("(null)", "()", "(\n)"):
        return {}
    if not re.fullmatch(r"\(\s*(?:\{\s*(?:HIDKeyboardModifierMapping(?:Src|Dst) = \d+;\s*){2}\},?\s*)*\)", table):
        raise ValueError("Unexpected hidutil mapping output")
    mapping = {}
    for entry in re.findall(r"\{([^}]+)\}", table):
        values = dict(re.findall(r"(HIDKeyboardModifierMapping(?:Src|Dst)) = (\d+);", entry))
        mapping[int(values[SOURCE])] = int(values[DESTINATION])
    return mapping


def apply_mapping(match):
    current = current_mapping(match)
    if current is None:
        return
    desired = {**current, RIGHT_COMMAND: F18}
    if desired.get(CAPS_LOCK) not in (F20, RIGHT_CONTROL):
        desired[CAPS_LOCK] = F20
    if desired == current:
        return
    payload = json.dumps({
        "UserKeyMapping": [
            {SOURCE: source, DESTINATION: target}
            for source, target in desired.items()
        ]
    })
    subprocess.run(
        [HIDUTIL, "property", "--matching", match, "--set", payload],
        check=True,
        stdout=subprocess.DEVNULL,
    )


if __name__ == "__main__":
    for match in MATCHES:
        apply_mapping(match)
