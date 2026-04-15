# Target ISA for NEORV32 (still RV32 even when using riscv64 toolchain)
MARCH ?= rv32im_zicsr_zifencei_zfinx   # alternative: rv32im_zicsr_zifencei
MABI  ?= ilp32

# Use the riscv64 multilib toolchain (it contains rv32 multilibs as you showed)
RISCV_PREFIX ?= riscv64-unknown-elf-

# Override default optimization goal
EFFORT = -Os

# Add extended debug symbols
USER_FLAGS += -ggdb -gdwarf-3

# Ensure the arch/abi are always applied (common.mk usually respects these)
USER_FLAGS += -march=$(MARCH) -mabi=$(MABI)

# Adjust processor IMEM size
USER_FLAGS += -Wl,--defsym,__neorv32_rom_size=32K

# Adjust processor DMEM size (Linker Visible Only)
USER_FLAGS += -Wl,--defsym,__neorv32_ram_size=1K

# Adjust maximum heap size
#USER_FLAGS += -Wl,--defsym,__neorv32_heap_size=1K

# Generate MAP file for layout
USER_FLAGS += -Wl,-Map=output.map

# Sim mode for UART0 (use XBUS)
#USER_FLAGS += -DUART0_SIM_MODE

# Additional sources
#APP_SRC += $(wildcard ./*.c)
#APP_INC += -I .

# Modify this variable to fit your NEORV32 setup (neorv32 home folder)
NEORV32_HOME ?= ../../..

include $(NEORV32_HOME)/sw/common/common.mk

# Copy to new hex & mem file
.PHONY: post_copy
post_copy: $(BIN)
	cp neorv32_raw_exe.hex sparkrv_imem_0.hex
	cp neorv32_raw_exe.hex sparkrv_imem.mem

all: $(BIN) post_copy