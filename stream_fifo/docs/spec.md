# Design spec: `stream_fifo`

A first-word-fall-through (FWFT) FIFO with valid/ready handshakes on both
sides. This kind of buffer sits between producer and consumer in link-layer
data paths (PCIe, USB, SerDes lanes). It absorbs backpressure without losing,
duplicating or reordering data.

## Parameters
| Name | Default | Meaning |
|---|---|---|
| `DATA_W` | 8 | width of one data word |
| `DEPTH` | 8 | number of entries (power of two) |
| `BUG` | 0 | planted bug for mutation testing (0 = correct) |

## Ports
| Port | Dir | Meaning |
|---|---|---|
| `clk`, `rst_n` | in | clock, asynchronous active-low reset |
| `s_valid` | in | upstream offers a word |
| `s_ready` | out | FIFO can accept a word |
| `s_data` | in | the word offered |
| `m_valid` | out | FIFO offers a word |
| `m_ready` | in | downstream can accept a word |
| `m_data` | out | the oldest stored word |
| `level` | out | number of stored words, 0..DEPTH |

## Rules (each one is checked somewhere in the testbench)
| ID | Rule |
|---|---|
| S1 | A **push** happens on a rising edge when `s_valid && s_ready`. A **pop** happens when `m_valid && m_ready`. |
| S2 | Words come out in exactly the order they went in. None are lost and none are duplicated. |
| S3 | `s_ready` is 1 exactly when `level < DEPTH`. The FIFO never refuses data while it has space and never accepts data while full. |
| S4 | `m_valid` is 1 exactly when `level > 0`. `m_data` is the oldest stored word (FWFT). |
| S5 | While `m_valid && !m_ready`, `m_valid` stays 1 and `m_data` does not change. |
| S6 | `level` changes by +1 per push and -1 per pop. A push and a pop in the same cycle leave it unchanged. |
| S7 | After reset, `level = 0`, `m_valid = 0` and `s_ready = 1`. |
| U1 | *(Upstream obligation)* Once `s_valid` rises, it stays high with stable `s_data` until accepted. |
