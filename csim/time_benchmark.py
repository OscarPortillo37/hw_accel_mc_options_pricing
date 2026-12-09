"""Measure one complete replay process, then repeated computation samples."""

import argparse
from datetime import datetime, timezone
import subprocess
import time


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("binary")
    parser.add_argument("trace")
    parser.add_argument("repetitions", type=int)
    args = parser.parse_args()
    if not 1 <= args.repetitions <= 100000:
        parser.error("repetitions must be between 1 and 100000")

    print("Single-repetition whole-process measurement", flush=True)
    start = datetime.now(timezone.utc).isoformat()
    begin = time.perf_counter_ns()
    result = subprocess.run([args.binary, args.trace, "1"], check=False)
    elapsed = (time.perf_counter_ns() - begin) / 1e9
    stop = datetime.now(timezone.utc).isoformat()
    print(f"Process start UTC: {start}")
    print(f"Process stop UTC: {stop}")
    print(f"Whole-process elapsed: {elapsed:.9f} seconds")
    print("Includes launch, parsing, allocation, initialization, computation, "
          "validation, output, and cleanup; excludes compilation.", flush=True)
    if result.returncode:
        print("FAILED: single-repetition replay; timing is not a valid matched result.",
              flush=True)
        return 1

    if args.repetitions > 1:
        print("\nRepeated computation statistics (separate process)", flush=True)
        result = subprocess.run(
            [args.binary, args.trace, str(args.repetitions)], check=False
        )
        if result.returncode:
            print("FAILED: repeated replay; benchmark report is incomplete.", flush=True)
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
