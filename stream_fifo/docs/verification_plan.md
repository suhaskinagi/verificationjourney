# Verification plan: `stream_fifo`

*Skill 1: turn a spec into intent.* Every rule in [spec.md](spec.md) maps to
at least one **check** (something that can fail) and at least one **coverage
point** (proof that the risky situation actually happened).

## 1. Feature → check → coverage
| Spec | Feature | How it is checked | How we know it was exercised |
|---|---|---|---|
| S2 | Ordering and data integrity | Scoreboard: reference queue, compare every output word | `words compared` > 0 in the report |
| S2 | No lost data | Scoreboard `check_phase`: queue must be empty at end | drain at end of every test |
| S3 | Refuse data when full | SVA `A_NO_OVERFLOW` | bins `LVL_FULL`, `PUSH_WHEN_FULL` |
| S3 | Use the full capacity | SVA `A_NO_LOST_CAPACITY` | bin `LVL_FULL` |
| S4 | Valid only when data is stored | SVA `A_VALID_MATCHES_LEVEL`, scoreboard "output with nothing written" | bins `LVL_EMPTY`, `POP_WHEN_EMPTY` |
| S5 | Output stable under backpressure | SVA `A_OUT_HOLD` | bin `STALL`, cover `C_STALL_THEN_POP` |
| S6 | Level bookkeeping | SVA `A_LEVEL_TRACKS`, `A_LEVEL_BOUND` | bins `PUSH_POP_SAME_CYCLE`, `POP_AT_FULL`, `PUSH_AT_EMPTY` |
| S7 | Reset values | SVA `A_VALID_MATCHES_LEVEL` from the first cycle after reset | every test |
| U1 | Our own driver obeys the protocol | SVA `ASM_IN_HOLD` | bin `PUSH_WHEN_FULL` (driver is forced to wait) |
| — | Testbench is really checking | Scoreboard fails if it compared nothing | — |

## 2. Stimulus strategy
| Test | Producer | Consumer | Targets |
|---|---|---|---|
| `smoke_test` | 20 words, random gaps | always ready | basic flow, push+pop in the same cycle |
| `random_test` | 500 words, random gaps | ready 60% | backpressure, random interleaving |
| `fill_drain_test` | 5 × 40-word bursts, no gaps | ready 10%, then 100% | **full**, push-while-full, pop-at-full, empty again |

## 3. Coverage goals
All 9 bins of the hit table must be hit by the regression (smoke + random + fill_drain).
In Vivado, the covergroup (`fifo_cg`, including the `level × operation` cross)
should be at 100%.

## 4. Done criteria
1. All tests pass on the correct design (`BUG=0`).
2. All coverage bins are hit.
3. Every planted bug (`BUG=1..6`) is caught by at least one test (mutation score 6/6).

## 5. Lessons learned while closing this plan
* `random_test` passes but **never fills the FIFO**. A 60%-ready consumer
  drains faster than the random producer fills. The bins `LVL_FULL`,
  `PUSH_WHEN_FULL` and `POP_AT_FULL` stay at 0. `fill_drain_test` was added
  to close that hole, and it is the only test that catches bugs 1, 2 and 6.
* Bug 1 (FIFO refuses data one slot early) is **invisible to the scoreboard**
  because no data is corrupted. Only an assertion (`A_NO_LOST_CAPACITY`) catches it.
* Bug 6 (corrupts only the word that fills the FIFO) is invisible to every
  assertion. Only the scoreboard catches it. Assertions and scoreboards
  complement each other.
