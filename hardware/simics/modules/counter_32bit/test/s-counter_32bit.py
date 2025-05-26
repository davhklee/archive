# Unit tests for edge-driven counter_32bit

import simics
import conf
import stest
import dev_util

def create_dut():
    dut = simics.pre_conf_object("dev", "counter_32bit")
    simics.SIM_add_configuration([dut], None)
    return conf.dev

def clk_iface(dev):
    return simics.SIM_get_port_interface(dev, "signal", "clk")

def pulse(dev):
    iface = clk_iface(dev)
    iface.signal_raise()
    iface.signal_lower()

dev = create_dut()
count = dev_util.Register_LE(dev.bank.regs, 0x00)
ctrl = dev_util.Register_LE(dev.bank.regs, 0x04)

stest.expect_equal(count.read(), 0)
stest.expect_equal(ctrl.read() & 0x1, 1)

# Five rising edges -> count == 5
for _ in range(5):
    pulse(dev)
stest.expect_equal(count.read(), 5)

# Disable: edges ignored
ctrl.write(0x0)
pulse(dev)
pulse(dev)
stest.expect_equal(count.read(), 5)

# Soft-reset clears: remains disabled
ctrl.write(0x2)
stest.expect_equal(count.read(), 0)
stest.expect_equal(ctrl.read() & 0x1, 0)

# Preload + enable + one edge
count.write(100)
ctrl.write(0x1)
pulse(dev)
stest.expect_equal(count.read(), 101)

# 32-bit wrap
count.write(0xFFFFFFFF)
pulse(dev)
stest.expect_equal(count.read(), 0)

