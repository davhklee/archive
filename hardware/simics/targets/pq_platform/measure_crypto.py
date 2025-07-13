# Counter-based performance helpers for pq_crypto on the combined platform.
#
# COUNT ticks once per PLL output period. The platform sets PLL to 1 MHz
# (1 us/tick @ 1 GHz sim clock) so (COUNT_after - COUNT_before) ~ microseconds.

import simics
import conf

# Opcodes (match pq_crypto.dml)
OP_KEM_KEYGEN = 0x10
OP_KEM_ENCAPS = 0x11
OP_KEM_DECAPS = 0x12
OP_DSA_KEYGEN = 0x20
OP_DSA_SIGN   = 0x21
OP_DSA_VERIFY = 0x22

OP_NAMES = {
    OP_KEM_KEYGEN: "KEM_KEYGEN",
    OP_KEM_ENCAPS: "KEM_ENCAPS",
    OP_KEM_DECAPS: "KEM_DECAPS",
    OP_DSA_KEYGEN: "DSA_KEYGEN",
    OP_DSA_SIGN:   "DSA_SIGN",
    OP_DSA_VERIFY: "DSA_VERIFY",
}

def _count():
    return int(conf.counter.bank.regs.COUNT)

def _status():
    return int(conf.crypto.bank.regs.STATUS)

def _busy():
    return (_status() & 0x1) != 0

def _done():
    return (_status() & 0x2) != 0

def _error():
    return (_status() & 0x4) != 0

def wait_crypto_done(max_cycles=10_000_000, step=1000):
    # Advance simulation until crypto DONE/ERROR or timeout.
    elapsed = 0
    while elapsed < max_cycles:
        st = _status()
        if (st & 0x2) or (st & 0x4):  # DONE or ERROR
            return True
        if not (st & 0x1) and elapsed > 0:
            # Not busy and not done - failed to start
            return False
        simics.SIM_run_command("run %d cycles" % step)
        elapsed += step
    return False

def measure_op(opcode, param, in_off=0, in_len=0, out_off=0x1800, label=None):
    # Snapshot counter_32bit, start one pq_crypto op, run until DONE, return result dict with count delta (PLL ticks).
    name = label or OP_NAMES.get(opcode, "OP_0x%02x" % opcode)
    regs = conf.crypto.bank.regs

    # Clear prior completion sticky
    regs.IRQ_STATUS = 0x3

    regs.OPCODE = opcode
    regs.PARAM = param
    regs.IN_OFF = in_off
    regs.IN_LEN = in_len
    regs.OUT_OFF = out_off
    regs.IRQ_ENABLE = 0x1

    c0 = _count()
    regs.CTRL = 0x1  # START

    ok = wait_crypto_done()
    c1 = _count()
    delta = (c1 - c0) & 0xFFFFFFFF

    # PLL period in sim cycles (platform default: 1000 -> 1 us/tick @ 1 GHz)
    period = int(conf.pll.bank.regs.PERIOD) or 1
    approx_cycles = delta * period
    approx_us = delta  # when PERIOD=1000 and freq=1 GHz

    result = {
        "op": name,
        "opcode": opcode,
        "param": param,
        "ok": ok and _done() and not _error(),
        "error_code": int(regs.ERROR_CODE),
        "out_len": int(regs.OUT_LEN),
        "count_before": c0,
        "count_after": c1,
        "count_delta": delta,
        "pll_period_cycles": period,
        "approx_sim_cycles": approx_cycles,
        "approx_us_at_1GHz_1MHz_pll": approx_us,
    }

    # Clear IRQ sticky so the line can drop
    regs.IRQ_STATUS = 0x3
    return result

def print_result(r):
    status = "OK" if r["ok"] else "FAIL(err=%u)" % r["error_code"]
    print(
        "%-12s PARAM=%-4s  COUNT delta=%u  (%u sim cycles, ~%u us)  OUT_LEN=%u  %s"
        % (
            r["op"],
            r["param"],
            r["count_delta"],
            r["approx_sim_cycles"],
            r["approx_us_at_1GHz_1MHz_pll"],
            r["out_len"],
            status,
        )
    )

def measure_all(param_kem=768, param_dsa=65):
    # Run one of each op and print counter base timings.
    # Minimal IN blobs so range checks pass (op does not parse contents)
    conf.crypto.bank.sram.word[0] = 0xdeadbeef

    tests = [
        (OP_KEM_KEYGEN, param_kem, 0, 0),
        (OP_KEM_ENCAPS, param_kem, 0, 64),
        (OP_KEM_DECAPS, param_kem, 0, 64),
        (OP_DSA_KEYGEN, param_dsa, 0, 0),
        (OP_DSA_SIGN,   param_dsa, 0, 64),
        (OP_DSA_VERIFY, param_dsa, 0, 64),
    ]
    print("=== pq_crypto performance (via counter_32bit / PLL ticks) ===")
    print(
            "PLL PERIOD=%u cycles/tick  (platform: 1 MHz => 1 COUNT ~ 1 us @ 1 GHz)"
        % int(conf.pll.bank.regs.PERIOD)
    )
    rows = []
    for op, param, in_off, in_len in tests:
        r = measure_op(op, param, in_off=in_off, in_len=in_len)
        print_result(r)
        rows.append(r)
    return rows

# Register CLK-friendly entry points on the Python global namespace used by @
def measure_kem_keygen(param=768):
    r = measure_op(OP_KEM_KEYGEN, param, in_len=0)
    print_result(r)
    return r

def measure_kem_encaps(param=768):
    r = measure_op(OP_KEM_ENCAPS, param, in_len=64)
    print_result(r)
    return r

def measure_kem_decaps(param=768):
    r = measure_op(OP_KEM_DECAPS, param, in_len=64)
    print_result(r)
    return r

def measure_dsa_keygen(param=65):
    r = measure_op(OP_DSA_KEYGEN, param, in_len=0)
    print_result(r)
    return r

def measure_dsa_sign(param=65):
    r = measure_op(OP_DSA_SIGN, param, in_len=64)
    print_result(r)
    return r

def measure_dsa_verify(param=65):
    r = measure_op(OP_DSA_VERIFY, param, in_len=64)
    print_result(r)
    return r

# Expose helpers to the Simics @ Python CLI
import __main__

__main__.measure_op = measure_op
__main__.measure_all = measure_all
__main__.measure_kem_keygen = measure_kem_keygen
__main__.measure_kem_encaps = measure_kem_encaps
__main__.measure_kem_decaps = measure_kem_decaps
__main__.measure_dsa_keygen = measure_dsa_keygen
__main__.measure_dsa_sign = measure_dsa_sign
__main__.measure_dsa_verify = measure_dsa_verify
__main__.wait_crypto_done = wait_crypto_done

