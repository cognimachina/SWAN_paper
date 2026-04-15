source clean_sim.sh

SIM_DIR=$(pwd)

echo $SIM_DIR

echo "Preparing file list"
echo "Using Std-Cell Memories for RV"

cp file_list_sparkrv_simulation.f file_list.f

sed -i '$a\ ../../tb/integ_rv_noc/tb_sparkrv3D.v' file_list.f

echo "Loading Module Xcelium"
echo "Module is:: $MODULEPATH"
#export MODULEPATH=/path/to/modulefiles:$MODULEPATH
module load cadence/xcelium/23.03.007

echo "Compiling & executing files"
xrun -64bit -messages -access +rwc -work neorv32 -f file_list.f -top neorv32.tb_sparkrv3D -v93 -timescale 1ns/1ps -input input.tcl #+define+INITIALIZE_MEM +define+VIRAGE_FAST_VERILOG #-gui

#work: Name of the working lib that will be used instead of default worklib nested in xcelium.d
#f: file list of all the rtl codes in order of execution
#top: name of top module . with the name of the working lib
#-v93: support features of VHDL 93
#timescale: timescale of all the verilog modules in the design
# commented for SRAM and other stuff

echo "UnLoading Module Xcelium"
module unload cadence/xcelium/23.03.00

#Extra lines for compiling and running
#chmod +x run_xcelium.sh
#./run_xcelium.sh

# rm -rf xcelium.d file_list.f *.out xrun.*