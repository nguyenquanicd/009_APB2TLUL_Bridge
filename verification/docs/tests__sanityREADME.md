# Result files / Các file kết quả

**EN:** `make` writes its logs to `verification/tests/sanity/`; Git ignores them. `make results` runs every check and writes the tracked summary [test_results.md](test_results.md), with the tool versions and the hash of every source file, and the rule report [tests__sanityrtl_check_report.md](tests__sanityrtl_check_report.md). Neither file is edited by hand.

**VI:** `make` ghi log vào `verification/tests/sanity/`; Git bỏ qua thư mục này. `make results` chạy mọi kiểm tra rồi ghi bản tóm tắt có trong Git [test_results.md](test_results.md), gồm phiên bản công cụ và mã băm của từng file nguồn, và báo cáo rule [tests__sanityrtl_check_report.md](tests__sanityrtl_check_report.md). Không sửa tay hai file này.

| Log | Command / Lệnh | Content / Nội dung |
|---|---|---|
| `rtl_check_run.log`, `rtl_check_report.md` | `make check` | Rule check; reasons of the remaining warnings in `lint/README.md` / kiểm rule |
| `lint_verilator*.log`, `lint_slang*.log` | `make lint` | Lint with PARA_INTG_EN = 0 and 1 / lint cho cả hai giá trị |
| `sim_base.log`, `sim_narrow.log`, `sim_wide.log`, `sim_intg.log`, `sim_intg_narrow.log` | `make verify` | Testbench, 42 assertions with hit counts, coverage bins / testbench, assertion, coverage |
| `param.log` | `make param` | 7 legal and 12 illegal parameter sets, with two tools / tham số hợp lệ và không hợp lệ |
| `struct.log` | `make struct` | Netlist checks: clock, reset, outputs from flip-flops, 2-FF synchronizer, no latch / kiểm cấu trúc netlist |
| `mutation.log` | `make mutation` | 45 faulty copies of the RTL, listed in `verification/tests/run_mutation.py` / 45 bản RTL cố ý sai |

**EN – Limits:** there is no formal proof, no UVM environment, no run of a sign-off CDC or RDC tool, no synthesis with a cell library and no timing analysis. The structure check is not a replacement for them.

**VI – Giới hạn:** chưa có chứng minh formal, môi trường UVM, công cụ CDC/RDC sign-off, tổng hợp với thư viện cell hay phân tích timing. Kiểm tra cấu trúc không thay thế các bước này.
