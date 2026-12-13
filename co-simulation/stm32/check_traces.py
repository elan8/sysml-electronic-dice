"""Check pin timing and measured currents independently of the MCU firmware."""
import csv
import hashlib
import json
import sys
from pathlib import Path

PIP_NAMES = ("topLeft", "topRight", "middleLeft", "center", "middleRight", "bottomLeft", "bottomRight")
PIPS = (0, 8, 65, 73, 99, 107, 119)


def check(run: Path) -> None:
    records = json.loads((run / "labwired-verdicts.json").read_bytes())
    if len(records) != 1 or records[0]["case_name"] != "DiceElf::playSixRolls":
        raise ValueError("expected one STM32 dice verdict")
    record = records[0]
    evidence = record["evidence"]
    if (record["verdict"] != "pass" or record["backend"] != "elf-modelica"
            or evidence["elf_backend"] != "labwired" or evidence["omitted_connections"] != "[]"):
        raise ValueError("LabWired did not pass the complete coupled circuit case")
    if not all(evidence.get(key) for key in ("elf_backend_version", "elf_host_sha256", "engine_receipt")):
        raise ValueError("the verdict did not record the LabWired and Rumoca identities")
    image_hash = hashlib.sha256((run / "dice.elf").read_bytes()).hexdigest()
    if not any(name.replace("\\", "/").endswith("/dice.elf") and value == image_hash for name, value in evidence.items()):
        raise ValueError("the verdict did not record the executed ELF hash")
    board = Path(json.loads(evidence["execution_config"])["elf"]["system"])
    board_hash = hashlib.sha256(board.read_bytes()).hexdigest()
    if not any(Path(name).name == board.name and value == board_hash for name, value in evidence.items()):
        raise ValueError("the verdict did not record the executed board manifest hash")
    trace = run / "labwired" / "DiceElf__playSixRolls.csv"
    with trace.open(newline="") as stream:
        samples = list(csv.DictReader(stream))
    if len(samples) != 801:
        raise ValueError(f"expected 801 samples, got {len(samples)}")
    transitions = []
    last = 0
    for tick, sample in enumerate(samples):
        if abs(float(sample["t"]) * 1000 - tick) > 1e-6:
            raise ValueError(f"sample {tick} is off its 1 ms boundary")
        levels = [float(sample[f"pd{index}"]) for index in range(7)]
        if not all(level in (0.0, 1.0) for level in levels):
            raise ValueError(f"sample {tick} has a non-digital output")
        mask = sum(int(level) << index for index, level in enumerate(levels))
        if mask != last:
            transitions.append((tick, PIPS.index(mask)))
            last = mask
        for index, name in enumerate(PIP_NAMES):
            current = float(sample[f"{name}.current"])
            active = mask & (1 << index)
            # Allow negligible signed roundoff at an algebraic zero.
            if not (0.002 <= current <= 0.005 if active else -1e-12 <= current < 0.00001):
                raise ValueError(f"{name} current at {tick} ms does not match GPIO")
    if [face for _, face in transitions] != [1, 2, 3, 4, 5, 6, 0]:
        raise ValueError(f"incorrect face sequence: {transitions}")
    expected = [29, 129, 229, 329, 429, 529, 779]
    if any(abs(tick - planned) > 1 for (tick, _), planned in zip(transitions, expected)):
        raise ValueError(f"transition is outside the 1 ms sample tolerance: {transitions}")
    if transitions[-1][0] - transitions[-2][0] != 250:
        raise ValueError(f"incorrect display timeout: {transitions[-2:]}")
    print(f"LabWired GPIO face transitions (ms, face): {transitions}")


if __name__ == "__main__":
    check(Path(sys.argv[1]))
