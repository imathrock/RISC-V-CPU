An index for all list of notes I take on RISC V.
### Old RV32I notes
[[RV32I ISA]]

### Femto RV replication
This document was supposed to replicate femto RV but ended up designing it completely on my own so this is just an opcode reference now. 
[[Quick opcode reference]]

### Sequential implementation
[[Register File]]
[[Memory]]
[[ALU]]
[[Decoder]]
[[Fetcher]]
[[Control]]
[[CPU]]
[[SoC]]

### Pipelined Implementation
For the pipelined implementation we are referring to the pulp platform pulpissimo core and incorporating it with other peripherals and removing the things that are not necessary.
[[Pulpissimo Implementation]]

After trying to implement pulpissimo I realized that it is a little too overpowered and not really necessary for our purposes. So a 4 stage pipelined implementation of the RISC V processor just like pulpissimo is in the works with a new verification methodology. The specsheet of the processor is:
[[RISC V pipelined specsheet]]
The folder that this document is in will also contain more documentation of the processor itself. 

### FPGA board
[[Genesys 2 vs DE1-SoC]]