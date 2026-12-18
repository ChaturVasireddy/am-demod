# Apply in the linked board design, where the CZT module-reference cells exist.
# The second synchronizer D pins and the downstream capture logic remain timed.
set_false_path -to [get_pins -hierarchical -regexp \
    {^.*/iq_fft_czt_axi_0/inst/(adc_request_sync_reg|capture_ack_sync_reg|capture_started_sync_reg)\[0\]/D$}]

# AD9361 MISO comes from the board. Only the first synchronizer input is asynchronous.
set_false_path -to [get_pins -hierarchical -regexp \
    {^.*/iq_fft_czt_axi_0/inst/gain_spi/miso_sync_reg\[0\]/D$}]

# The reset chain asserts through the asynchronous preset pins and shifts
# out reset on adc_clk. Its Q-to-D release path remains timed.
set_false_path -to [get_pins -hierarchical -regexp \
    {^.*/iq_fft_czt_axi_0/inst/adc_reset_sync_reg\[[01]\]/PRE$}]
