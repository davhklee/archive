puts $master_service_path
puts [jtag_debug_sense_clock $master_service_path]
puts [jtag_debug_sample_clock $master_service_path]
puts [jtag_debug_sample_reset $master_service_path]

master_write_32 $master_service_path 0x24 [expr {int(rand() * 0xffffffff)}]
master_write_32 $master_service_path 0x20 [expr {int(rand() * 0xffffffff)}]
master_write_32 $master_service_path 0x1c [expr {int(rand() * 0xffffffff)}]
master_write_32 $master_service_path 0x18 [expr {int(rand() * 0xffffffff)}]
master_write_32 $master_service_path 0x14 [expr {int(rand() * 0xffffffff)}]
master_write_32 $master_service_path 0x10 [expr {int(rand() * 0xffffffff)}]
master_write_32 $master_service_path 0xc [expr {int(rand() * 0xffffffff)}]
master_write_32 $master_service_path 0x8 [expr {int(rand() * 0xffffffff)}]
master_write_32 $master_service_path 0x4 [expr {int(rand() * 0xffffffff)}]
master_write_32 $master_service_path 0x0 [expr {int(rand() * 0xffffffff)}]

master_read_32 $master_service_path 0x0 20

