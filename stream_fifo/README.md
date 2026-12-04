# UVM Verification of a Valid/Ready Stream FIFO

A small but complete **SystemVerilog / UVM** verification project: a
valid/ready FIFO, the kind of buffer found in every link-layer data path
(PCIe, USB, SerDes), verified with a constrained-random UVM testbench,
SystemVerilog Assertions, functional coverage and **mutation testing**.

**Result:** 3 tests, 7 assertions and 9 coverage bins catch **6 of 6**
deliberately planted RTL bugs. The smoke test alone catches only 2.

## What this project shows
| Skill | Where |
|---|---|
| Spec → verification plan | [`docs/spec.md`](docs/spec.md), [`docs/verification_plan.md`](docs/verification_plan.md) |
| UVM testbench (agents, sequences, driver, monitor, scoreboard, env, tests) | [`tb/`](tb) |
| SystemVerilog Assertions + cover properties | [`tb/fifo_sva.sv`](tb/fifo_sva.sv) |
| Functional coverage and coverage closure | [`tb/fifo_coverage.svh`](tb/fifo_coverage.svh) |
| "Skeptic" checks: fails if the scoreboard never compares | [`tb/fifo_scoreboard.svh`](tb/fifo_scoreboard.svh) |
| Mutation testing: 6 planted bugs selected by a `BUG` parameter | [`rtl/stream_fifo.sv`](rtl/stream_fifo.sv) |
| Python flow automation (compile, run, regression, report) | [`scripts/run.py`](scripts/run.py) |

## Testbench architecture
```
             +----------------------- fifo_env ------------------------+
 rand_seq -> | in_agent : sequencer -> in_driver ----> s_valid/s_data  |
 burst_seq   |            monitor (IN) --+                             |
             |                           +--> scoreboard (ref queue)   |
             | out_agent: monitor (OUT) -+                             |
             |            ready_driver ------------> m_ready (random)  |
             | coverage  (samples every clock)                          |
             +----------------------------------------------------------+
                         fifo_sva (bound to the DUT pins)
```

## Mutation results (seed 1)
| Bug | What is broken | smoke | random | fill_drain | Caught by |
|---|---|---|---|---|---|
| 1 | refuses data one entry too early | pass | pass | **FAIL** | assertions only |
| 2 | accepts data when full | pass | pass | **FAIL** | scoreboard + assertions |
| 3 | `m_valid` before data is stored | **FAIL** | **FAIL** | **FAIL** | scoreboard + assertions |
| 4 | read pointer ignores `m_ready` | pass | **FAIL** | **FAIL** | scoreboard + assertions |
| 5 | level wrong on push + pop | **FAIL** | **FAIL** | **FAIL** | scoreboard + assertions |
| 6 | corrupts the word that fills the FIFO | pass | pass | **FAIL** | scoreboard only |

Key findings:
* `random_test` passes but **never fills the FIFO**. Coverage exposed the
  hole and `fill_drain_test` closed it. Three bugs live only in that corner.
* Bug 1 corrupts no data, so only an assertion sees it. Bug 6 breaks no
  protocol rule, so only the scoreboard sees it. Both kinds of check are needed.

## How to run (Vivado simulator, free)
```
# Windows: open "Vivado <version> Tcl Shell".  Linux: source <Vivado>/settings64.sh
cd stream_fifo_dv
python scripts/run.py                              # smoke_test, correct design
python scripts/run.py --test random_test
python scripts/run.py --test fill_drain_test --bug 2
python scripts/run.py --test random_test --gui     # waveforms
python scripts/run.py --mutation                   # full bug-catch table
```
Requires Vivado 2020.2 or newer (UVM 1.2 is built into xsim) and Python 3.

## Files
```
rtl/stream_fifo.sv        DUT with selectable planted bugs
tb/fifo_if.sv             interface
tb/fifo_sva.sv            assertions + cover properties
tb/fifo_pkg.sv            package that includes all classes below
tb/stream_item.svh        transaction
tb/stream_seqs.svh        random and burst sequences
tb/stream_drivers.svh     upstream driver + random-backpressure driver
tb/stream_monitor.svh     monitor (used on both sides)
tb/fifo_scoreboard.svh    reference-queue scoreboard
tb/fifo_coverage.svh      covergroup + coverage-hole table
tb/fifo_env.svh           agents + environment
tb/fifo_tests.svh         smoke / random / fill_drain / regression tests
tb/tb_top.sv              top module
scripts/run.py            Vivado runner + mutation regression
docs/                     spec, verification plan, learning path
```
