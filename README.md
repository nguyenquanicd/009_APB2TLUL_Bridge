# APB4-to-TL-UL Bridge

## IP overview and status

Bridge from an APB4 completer interface to a TL-UL manager interface.

**Status:** specification v0.2. Rule check, lint, simulation of five configurations, parameter test, netlist structure check and mutation run are recorded in [verification/docs/test_results.md](verification/docs/test_results.md). Not done: synthesis with a cell library, static timing analysis, sign-off CDC/RDC, gate-level simulation and formal proof.

**Integration, new in v0.2:** the input `i_ctrl_pprot_filter_en` must be connected. 0 ignores PPROT, as before; 1 rejects unprivileged and non-secure accesses with PSLVERR (`PARA_PPROT_CHK` selects which). It may be asynchronous. For an OpenTitan fabric that checks the bus integrity set `PARA_INTG_EN = 1` and `PARA_A_USER_W = 23`.

## Directory structure

~~~text
README.md                 This file
LICENSE                   Usage terms
Makefile                  All checks, see `make help`
spec/                     Specification, figures, bug summary, process log
rtl/                      Synthesizable RTL and filelist.f
lint/                     Reasons of the remaining rule-check warnings
sdc/                      Template of the timing constraints (600 MHz clock, assumed I/O delays)
research/                 Research record of reference IPs
review/                   Review reports of 2026-12-26 and their evidence
bug_report/, bug_fix/     Bugs and the evidence of each fix
verification/docs/        Verification notes and test_results.md
verification/env/         Testbench, coverage, parameter check
verification/tests/       Protocol assertions and check scripts
~~~

## Tổng quan IP và trạng thái

Bridge from an APB4 completer interface to a TL-UL manager interface.

**Trạng thái:** đặc tả v0.2. Kết quả kiểm rule, lint, mô phỏng năm cấu hình, kiểm tham số, kiểm cấu trúc netlist và mutation nằm trong [verification/docs/test_results.md](verification/docs/test_results.md). Chưa làm: tổng hợp với thư viện cell, phân tích timing, CDC/RDC sign-off, mô phỏng gate-level và formal.

**Tích hợp, mới ở v0.2:** phải nối input `i_ctrl_pprot_filter_en`. Mức 0 bỏ qua PPROT như trước; mức 1 từ chối truy cập unprivileged và non-secure bằng PSLVERR (`PARA_PPROT_CHK` chọn loại nào). Tín hiệu được phép bất đồng bộ. Với fabric OpenTitan có kiểm integrity, đặt `PARA_INTG_EN = 1` và `PARA_A_USER_W = 23`.

## Cấu trúc thư mục

~~~text
README.md                 File này
LICENSE                   Điều khoản sử dụng
Makefile                  Mọi kiểm tra, xem `make help`
spec/                     Đặc tả, hình, tổng hợp bug, nhật ký
rtl/                      RTL tổng hợp được và filelist.f
lint/                     Lý do của các cảnh báo rule còn lại
sdc/                      Mẫu ràng buộc timing (clock 600 MHz, độ trễ I/O giả định)
research/                 Nhật ký nghiên cứu IP tham khảo
review/                   Báo cáo review 2026-12-26 và bằng chứng
bug_report/, bug_fix/     Danh sách bug và bằng chứng của từng bản sửa
verification/docs/        Tài liệu verification và test_results.md
verification/env/         Testbench, coverage, kiểm tham số
verification/tests/       Protocol assertion và script kiểm tra
~~~

## English

Run `make verify` in the repository root for the five simulation configurations; it needs only GNU make, a POSIX shell (Linux, MSYS2 or Git Bash) and Icarus Verilog. Run `make all` to add the rule check, lint, parameter test and structure check, `make results` to repeat everything with a second seed and the mutation run and to write the result file, and `make help` for every target and option.

The rule-check and lint scripts are not part of this repository. The Makefile looks for them in the sibling repository `VLSIT_CODEX_CLAUDE_SKILLS` and then in `~/.claude/skills`; for another place, run `make all SKILL=<folder of vlsit_rtl_check.py>`.

## Tiếng Việt

Chạy `make verify` ở thư mục gốc để mô phỏng năm cấu hình; chỉ cần GNU make, POSIX shell (Linux, MSYS2 hoặc Git Bash) và Icarus Verilog. `make all` chạy thêm kiểm rule, lint, kiểm tham số và kiểm cấu trúc; `make results` chạy lại tất cả với seed thứ hai cùng mutation rồi ghi file kết quả; `make help` liệt kê mọi target và tùy chọn.

Script kiểm rule và lint không nằm trong repository này. Makefile tìm chúng ở repository bên cạnh `VLSIT_CODEX_CLAUDE_SKILLS`, rồi ở `~/.claude/skills`; nếu nằm chỗ khác, chạy `make all SKILL=<thư mục chứa vlsit_rtl_check.py>`.
