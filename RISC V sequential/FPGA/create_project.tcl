# Creates de1_riscv.qpf / .qsf (both untracked). Run from this folder:
#   quartus_sh -t create_project.tcl
project_new de1_riscv -overwrite

set_global_assignment -name FAMILY "Cyclone V"
set_global_assignment -name DEVICE 5CSEMA5F31C6
set_global_assignment -name TOP_LEVEL_ENTITY de1_soc_top
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name NUM_PARALLEL_PROCESSORS ALL

foreach f {
    "../Register file/regfile.v"
    "../Memory/memory.v"
    "../ALU/ALU.v"
    "../Decoder/Decoder.v"
    "../Fetcher/Fetcher.v"
    "../Control/Control.v"
    "../CPU/CPU.v"
    "../IO/io.v"
    "../SoC/soc.v"
    "de1_soc_top.v"
} {
    set_global_assignment -name SYSTEMVERILOG_FILE $f
}
set_global_assignment -name SDC_FILE de1_soc.sdc
set_global_assignment -name VERILOG_MACRO "NO_DIV"

set pins {
    CLOCK_50 AF14
    KEY[0] AA14  KEY[1] AA15  KEY[2] W15   KEY[3] Y16
    SW[0] AB12   SW[1] AC12   SW[2] AF9    SW[3] AF10   SW[4] AD11
    SW[5] AD12   SW[6] AE11   SW[7] AC9    SW[8] AD10   SW[9] AE12
    LEDR[0] V16  LEDR[1] W16  LEDR[2] V17  LEDR[3] V18  LEDR[4] W17
    LEDR[5] W19  LEDR[6] Y19  LEDR[7] W20  LEDR[8] W21  LEDR[9] Y21
    HEX0[0] AE26 HEX0[1] AE27 HEX0[2] AE28 HEX0[3] AG27 HEX0[4] AF28 HEX0[5] AG28 HEX0[6] AH28
    HEX1[0] AJ29 HEX1[1] AH29 HEX1[2] AH30 HEX1[3] AG30 HEX1[4] AF29 HEX1[5] AF30 HEX1[6] AD27
    HEX2[0] AB23 HEX2[1] AE29 HEX2[2] AD29 HEX2[3] AC28 HEX2[4] AD30 HEX2[5] AC29 HEX2[6] AC30
    HEX3[0] AD26 HEX3[1] AC27 HEX3[2] AD25 HEX3[3] AC25 HEX3[4] AB28 HEX3[5] AB25 HEX3[6] AB22
    HEX4[0] AA24 HEX4[1] Y23  HEX4[2] Y24  HEX4[3] W22  HEX4[4] W24  HEX4[5] V23  HEX4[6] W25
    HEX5[0] V25  HEX5[1] AA28 HEX5[2] Y27  HEX5[3] AB27 HEX5[4] AB26 HEX5[5] AA26 HEX5[6] AA25
}
foreach {port pin} $pins {
    set_location_assignment PIN_$pin -to $port
    set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $port
}

project_close
