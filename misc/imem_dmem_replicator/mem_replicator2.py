# MEM File copier for SparkRV / NEORV32
# Creates copies of mem files for the selected grid
# Fixed folders:
#   - Reads from:  ./input
#   - Writes to:  ./output
#
# Input files (assumed to exist):
#   input/sparkrv_imem.mem, input/sparkrv_dmem.mem, ...
#
# Output files:
#   output/sparkrv_imem<xx><yy><zz>.mem
#
# Behavior:
#   - If ./output exists, it is deleted first (then recreated).
#
# Example:
#   python mem_replicator2.py --grid 2 1 1 --parts 1 --prefix "sparkrv_imem"
#   python mem_replicator2.py --grid 2 1 1 --parts 1 --prefix "sparkrv_dmem"
#   python mem_replicator2.py --grid 4 4 4 --parts 1 --prefix "sparkrv_imem"
#   python mem_replicator2.py --grid 4 4 4 --parts 1 --prefix "sparkrv_dmem"

from pathlib import Path
import argparse
import sys
import shutil

INPUT_DIR = Path("input")
OUTPUT_DIR = Path("output")
DEFAULT_PREFIX = "sparkrv_dmem"

def copy_mem_images(
    grid_x: int,
    grid_y: int,
    grid_z: int,
    num_parts: int,
    prefix: str = DEFAULT_PREFIX,
) -> None:
    # Remove output directory if it exists previously
    if OUTPUT_DIR.exists():
        shutil.rmtree(OUTPUT_DIR)
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    # Read all input parts once
    inputs = []
    for k in range(num_parts):
        in_file = INPUT_DIR / f"{prefix}.mem"
        # Assume file exists; Python will raise if not
        inputs.append(in_file.read_bytes())

    # Create copies for each node
    for xx in range(grid_x):
        for yy in range(grid_y):
            for zz in range(grid_z):
                node_tag = f"{xx}{yy}{zz}"  # e.g. "121"
                for k, data in enumerate(inputs):
                    out_file = OUTPUT_DIR / f"{prefix}{node_tag}.mem"
                    out_file.write_bytes(data)

    total = grid_x * grid_y * grid_z * num_parts
    print(f"Done. Wrote {total} file(s) into ./{OUTPUT_DIR.as_posix()}/")


def main():
    parser = argparse.ArgumentParser(
        description="Copy neorv32_mem_image_*.hex from ./input to per-node images in ./output"
    )
    parser.add_argument(
        "--grid",
        nargs=3,
        type=int,
        metavar=("XX", "YY", "ZZ"),
        required=True,
        help="Grid size, e.g. --grid 4 4 4",
    )
    parser.add_argument(
        "--parts",
        type=int,
        default=1,
        help="Number of input parts/files, e.g. 1 -> _0.hex only, 2 -> _0.hex and _1.hex",
    )
    parser.add_argument(
        "--prefix",
        type=str,
        default=DEFAULT_PREFIX,
        help=f'Filename prefix (default: "{DEFAULT_PREFIX}")',
    )

    args = parser.parse_args()

    if args.parts < 1:
        print("ERROR: --parts must be >= 1", file=sys.stderr)
        sys.exit(2)

    xx, yy, zz = args.grid
    if xx < 1 or yy < 1 or zz < 1:
        print("ERROR: grid dimensions must be >= 1", file=sys.stderr)
        sys.exit(2)

    copy_mem_images(xx, yy, zz, args.parts, prefix=args.prefix)


if __name__ == "__main__":
    main()