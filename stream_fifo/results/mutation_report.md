| Bug | What is broken | smoke_test | random_test | fill_drain_test |
|---|---|---|---|---|
| 0 | correct design | pass | pass | pass |
| 1 | refuses data one entry too early | pass | CAUGHT (SVA x19) | CAUGHT (SVA x1482) |
| 2 | accepts data when full (overwrite) | pass | CAUGHT (SB x7, SVA x46) | CAUGHT (SB x138, SVA x1705) |
| 3 | m_valid before data is stored | CAUGHT (SB x21, SVA x20) | CAUGHT (SB x492, SVA x322) | CAUGHT (SB x1, SVA x11) |
| 4 | read pointer ignores m_ready | pass | CAUGHT (SB x306, SVA x388) | CAUGHT (SB x20, SVA x362) |
| 5 | level wrong on push+pop | CAUGHT (SB x28, SVA x13) | CAUGHT (SB x745, SVA x334) | CAUGHT (SB x186, SVA x45) |
| 6 | flips LSB of word that fills FIFO | pass | CAUGHT (SB x17) | CAUGHT (SB x158) |

Bugs caught by the regression: **6 / 6**  (seed 1). Bug 0 must pass every test.
