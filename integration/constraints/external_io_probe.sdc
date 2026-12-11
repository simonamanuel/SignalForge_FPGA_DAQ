# Capability probe, NOT an applied signoff constraint set.
create_clock -name FTDI_CLK_60MHZ -period 16.666667 [get_ports FTDI_CLK_60MHZ]
set_input_delay -clock FTDI_CLK_60MHZ -max 9.0 [get_ports FTDI_RXF_N]
