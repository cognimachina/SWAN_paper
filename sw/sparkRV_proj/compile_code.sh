#!/bin/bash

# Check if make is installed
if ! command -v make >/dev/null 2>&1; then
    echo "Error: 'make' is not installed."
    exit 0
fi

echo "make is installed."

if command -v riscv32-unknown-elf-gcc >/dev/null 2>&1; then
    echo "RiscV compiler(riscv32-unknown-elf-gcc) found:"
    riscv32-unknown-elf-gcc --version | head -n 1
    #now overwrite make file from correct one(RV32) to the project directory
    echo "Installing correct make file for the compiler(riscv32-unknown-elf-gcc):"
    echo "This version may require re-compilation of the image_gen code with gcc (if it fails):"
    cp -f $../../misc/cfg_make/makefile_rv32 $../../sw/sparkRV_proj/makefile
    echo "makefile copied to project"
else
    echo "Error: riscv32-unknown-elf-gcc not found."
    #load module on server
    if command -v module >/dev/null 2>&1; then
        echo "riscv32-unknown-elf-gcc not found. Trying module load experimental/riscv-gnu-toolchain ..."
        if module load experimental/riscv-gnu-toolchain 2>/dev/null; then
            module list
            echo "Module loaded successfully."
            #check now the compiler
            if command -v riscv64-unknown-elf-gcc >/dev/null 2>&1; then
                echo "RiscV compiler(riscv64-unknown-elf-gcc) found:"
                riscv64-unknown-elf-gcc --version | head -n 1
                #now overwrite make file from correct one(RV64) to the project directory
                echo "Installing correct make file for the compiler(riscv64-unknown-elf-gcc):"
                cp -f ../../misc/cfg_make/makefile_rv64 ../../sw/sparkRV_proj/makefile
                echo "makefile copied to project"
            else
                echo "Error: riscv64-unknown-elf-gcc not found."
                exit 3
            fi
        else
            echo "Warning: module experimental/riscv-gnu-toolchain not found."
            exit 2
        fi
    else
        echo "Warning: 'module' command is not available."
        exit 1
    fi
fi

# Ensure image_gen helper is executable (needed by make check)
if [ -f ../../sw/image_gen/image_gen ] && [ ! -x ../../sw/image_gen/image_gen ]; then
    chmod +x ../../sw/image_gen/image_gen 2>/dev/null || true
fi

#check make for toolchain
OUTPUT=$(make check 2>&1)
#echo "$OUTPUT"
if echo "$OUTPUT" | grep -q "Toolchain check OK"; then
    echo "Toolchain verification successful."
else
    echo "ERROR: Toolchain check failed."
    exit 4
fi

#compile & install code(IMEM) init files
echo "***compiling C code for SparkRV***"
make clean hex

echo "memory init files copied to sim directory***"