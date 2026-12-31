# APB4-to-TL-UL Bridge

## Contents / Mục lục

- [1. Overview / Tổng quan](#1-overview--tổng-quan)
- [2. Features / Tính năng](#2-features--tính-năng)
- [3. Parameters / Tham số](#3-parameters--tham-số)
- [4. Block diagram / Sơ đồ khối](#4-block-diagram--sơ-đồ-khối)
- [5. Directory structure / Cấu trúc thư mục](#5-directory-structure--cấu-trúc-thư-mục)
- [6. Verification status / Trạng thái kiểm tra](#6-verification-status--trạng-thái-kiểm-tra)
- [7. Documents / Tài liệu](#7-documents--tài-liệu)
- [8. Author and revision / Tác giả và phiên bản](#8-author-and-revision--tác-giả-và-phiên-bản)

## 1. Overview / Tổng quan

**EN:** This bridge lets an APB4 requester access 32-bit registers on a TL-UL bus. It is an APB4 completer (Arm IHI 0024 Issue D, APB4 signals) on one side and a TL-UL host (OpenTitan profile) on the other, in one clock domain, with one outstanding request. The clock target is 600 MHz. Status: specification v0.2 (draft); all 15 recorded bugs are closed and every check of section 6 passes. Not done: synthesis with a cell library, static timing analysis, sign-off CDC/RDC, gate-level simulation and formal property proof, so 600 MHz is not proven yet.

**VI:** Bridge này cho một APB4 requester truy cập thanh ghi 32 bit trên bus TL-UL. Một phía là APB4 completer (Arm IHI 0024 Issue D, tín hiệu APB4), phía kia là TL-UL host (theo OpenTitan), trong một miền clock, mỗi lúc một request. Mục tiêu clock là 600 MHz. Trạng thái: đặc tả v0.2 (bản nháp); cả 15 bug đã ghi nhận đều đóng và mọi kiểm tra ở mục 6 đều PASS. Chưa làm: tổng hợp với thư viện cell, phân tích timing tĩnh, CDC/RDC sign-off, mô phỏng gate-level và chứng minh formal, nên mức 600 MHz chưa được chứng minh.

### Integration notes / Lưu ý tích hợp

| Topic / Chủ đề | Requirement / Yêu cầu |
|---|---|
| Access size / Kích thước truy cập | Only word-aligned addresses and full-strobe writes; anything else completes with PSLVERR and sends no TL-UL request / Chỉ nhận địa chỉ chẵn word và ghi đủ strobe; trường hợp khác trả PSLVERR và không gửi request TL-UL |
| `i_ctrl_pprot_filter_en` | Must be connected; may be asynchronous. 0 ignores PPROT, 1 rejects unprivileged and non-secure accesses with PSLVERR / Phải nối; được phép bất đồng bộ. 0 bỏ qua PPROT, 1 từ chối truy cập unprivileged và non-secure bằng PSLVERR |
| OpenTitan bus integrity / Integrity của OpenTitan | Set `PARA_INTG_EN = 1` and `PARA_A_USER_W = 23` when the fabric checks it / Đặt hai tham số này khi fabric có kiểm integrity |
| Reset | Release it synchronously to the clock and reset the APB requester and the TL-UL side together with the bridge / Nhả đồng bộ với clock và reset APB requester cùng phía TL-UL với bridge |
| No timeout / Không có timeout | A device that never answers blocks the APB bus / Thiết bị không bao giờ trả lời sẽ treo bus APB |
| Source ID | Keep `PARA_SRC_ID` below 2^(`PARA_SRC_W` - N), where N is the number of source bits added by the sockets / Giữ `PARA_SRC_ID` nhỏ hơn giá trị này, N là số bit source mà các socket thêm vào |
| Synchronizer cell / Cell đồng bộ | `VLSIT_CELL_SYNC_2FF_RN.sv` is a model; replace it with the library cell / là model, thay bằng cell thư viện |
| Timing | At 600 MHz about 0.70 ns is left for the input logic if half of the period is used outside the IP; the deepest path has 9 gate levels with a delay-driven mapping (specification 13.2). The delays in [the SDC template](sdc/m_apb_tlul_bridge.sdc) are assumed / Ở 600 MHz còn khoảng 0.70 ns cho logic ngõ vào nếu một nửa chu kỳ dùng ngoài IP; đường sâu nhất có 9 mức cổng khi tối ưu theo tốc độ. Độ trễ trong file SDC là giả định |

## 2. Features / Tính năng

| Group / Nhóm | Feature / Tính năng | Status / Trạng thái |
|---|---|---|
| Function / Chức năng | FEAT-001: APB4 full-strobe write to TL-UL PutFullData / Ghi APB4 đủ strobe thành PutFullData | Implemented |
| Function / Chức năng | FEAT-002: APB4 read to TL-UL Get / Đọc APB4 thành Get | Implemented |
| Performance / Hiệu năng | FEAT-003: early launch of the request at the Setup edge; 4 cycles per transfer with a prompt device, 3 with a same-cycle response / Gửi request sớm ở cạnh Setup; 4 chu kỳ mỗi transfer, 3 khi có response cùng chu kỳ | Implemented |
| Error / Lỗi | FEAT-004: local PSLVERR for a partial strobe or a misaligned address, 1 Access cycle / PSLVERR cục bộ khi strobe thiếu hoặc địa chỉ lệch, 1 chu kỳ Access | Implemented |
| Error / Lỗi | FEAT-005: response check of `d_error`, `d_opcode` and `d_source` / Kiểm response theo `d_error`, `d_opcode`, `d_source` | Implemented |
| Performance / Hiệu năng | FEAT-006: back-to-back transfers with PSEL held high / Transfer liên tiếp khi PSEL giữ cao | Implemented |
| Security / Bảo mật | FEAT-007: PPROT filter switched by an asynchronous input through a 2-FF synchronizer / Bộ lọc PPROT bật bằng input bất đồng bộ qua bộ đồng bộ 2-FF | Implemented |
| Security / Bảo mật | FEAT-008: OpenTitan command and data integrity in `a_user`, optional with `PARA_INTG_EN = 1` / Sinh integrity của OpenTitan trong `a_user`, tùy chọn | Implemented |

## 3. Parameters / Tham số

Top module / Module top: `m_apb_tlul_bridge`

| Parameter / Tham số | Default / Mặc định | Valid values / Giá trị hợp lệ | Description / Mô tả |
|---|---|---|---|
| `PARA_ADDR_W` | `32` | legal range is 16 to 32 (bit) | width of the byte address on both buses. |
| `PARA_SRC_W` | `8` | legal range is 1 to 8 (bit) | width of the TL-UL source identifier on channels A and D. |
| `PARA_SRC_ID` | `'0` | 0 to 2^PARA_SRC_W - 1 | constant source identifier of every request; it fits PARA_SRC_W bits. |
| `PARA_A_USER_W` | `1` | legal range is 1 to 32 (bit) | width of the a_user bits; OpenTitan uses 23 with the bus integrity. |
| `PARA_D_SINK_W` | `1` | legal range is 1 to 4 (bit) | width of the unused d_sink input; it has no effect on behavior. |
| `PARA_D_USER_W` | `1` | legal range is 1 to 32 (bit) | width of the unused d_user input; it has no effect on behavior. |
| `PARA_INTG_EN` | `0` | 0 or 1; default is 0. The value 1 needs PARA_A_USER_W of 18 or more | 1 = generate the OpenTitan bus integrity in a_user, 0 = a_user is zero. |
| `PARA_PPROT_CHK` | `3` | 1 to 3 | PPROT checks of the filter; bit 0 wants privileged, bit 1 wants secure. |

## 4. Block diagram / Sơ đồ khối

![Block diagram of m_apb_tlul_bridge](spec/figures/block_diagram.svg)

**EN:** `m_apb_if` answers the APB side: it detects the Setup phase, checks the request and holds the completion. `m_tlul_if` holds channel A in flip-flops and checks the response; it contains the integrity generator `m_tlul_intg_gen` when `PARA_INTG_EN = 1`. `m_ctrl_sync` synchronizes the PPROT filter control. The insides of both modules and the two state diagrams are in the specification, sections 5.2 and 10.1, with editable draw.io sources in `spec/figures/`.

**VI:** `m_apb_if` phụ trách phía APB: nhận pha Setup, kiểm request và giữ kết quả trả về. `m_tlul_if` giữ kênh A trong flip-flop và kiểm response; khối này chứa bộ sinh integrity `m_tlul_intg_gen` khi `PARA_INTG_EN = 1`. `m_ctrl_sync` đồng bộ tín hiệu bật bộ lọc PPROT. Sơ đồ bên trong hai module và hai sơ đồ trạng thái nằm ở mục 5.2 và 10.1 của đặc tả, nguồn draw.io chỉnh sửa được nằm trong `spec/figures/`.

## 5. Directory structure / Cấu trúc thư mục

```text
009_APB2TLUL_Bridge/
├── bug_fix/       # Evidence of each bug fix / Bằng chứng của từng bản sửa bug
├── bug_report/    # Bug reports / Báo cáo bug
├── lint/          # Reasons of the remaining rule-check warnings / Lý do của các cảnh báo rule còn lại
├── research/      # Research record of reference IPs / Nhật ký nghiên cứu IP tham khảo
├── review/        # Review reports and their evidence / Báo cáo review và bằng chứng
├── rtl/           # Synthesizable RTL and filelist.f / RTL tổng hợp được và filelist.f
├── sdc/           # Timing constraints, 600 MHz clock / Ràng buộc timing, clock 600 MHz
├── spec/          # Specification, figures, bug summary, process log / Đặc tả, hình, tổng hợp bug, nhật ký
├── verification/  # Testbench, assertions, coverage, scripts, results / Testbench, assertion, coverage, script, kết quả
├── LICENSE        # Usage terms / Điều khoản sử dụng
├── Makefile       # All checks, see `make help` / Mọi kiểm tra, xem `make help`
└── README.md
```

## 6. Verification status / Trạng thái kiểm tra

### 6.1 Verification tools / Công cụ kiểm tra

Versions and results / Phiên bản và kết quả: [test_results.md](verification/docs/test_results.md), 2027-01-01.

| Tool / Công cụ | Version / Phiên bản | Used for / Dùng cho |
|---|---|---|
| Icarus Verilog | 14.0 (devel) | Simulation, parameter test, mutation run / Mô phỏng, kiểm tham số, mutation |
| Verilator | 5.055 devel | Lint, 0 warnings / Lint, 0 cảnh báo |
| slang | 12.1.0 | Lint, 0 warnings; parameter test / Lint, 0 cảnh báo; kiểm tham số |
| Yosys | 0.72+51 | Netlist structure check / Kiểm cấu trúc netlist |
| VLSIT RTL rule check | Not available / Chưa có (version not recorded / không ghi phiên bản) | Coding rules, [PASS](verification/docs/tests__sanityrtl_check_report.md); remaining warnings in [lint/README.md](lint/README.md) / Rule viết RTL |

### 6.2 Environment and test specification / Môi trường và đặc tả kiểm tra

**EN:** The testbench drives APB transfers against a TL-UL device model with random delays and errors, and uses protocol assertions, a coverage module and a parameter check. `make verify` runs the five simulation configurations and needs only GNU make, a POSIX shell (Linux, MSYS2 or Git Bash) and Icarus Verilog. `make all` adds the rule check, lint, parameter test and structure check. `make results` repeats everything with a second seed and the mutation run and writes the result file. The rule-check and lint scripts are not part of this repository; the Makefile looks for them in the sibling repository `VLSIT_CODEX_CLAUDE_SKILLS` and then in `~/.claude/skills`, or in the folder given with `SKILL=`.

**VI:** Testbench phát transfer APB tới một model thiết bị TL-UL có độ trễ và lỗi ngẫu nhiên, dùng protocol assertion, module coverage và module kiểm tham số. `make verify` mô phỏng năm cấu hình và chỉ cần GNU make, POSIX shell (Linux, MSYS2 hoặc Git Bash) và Icarus Verilog. `make all` thêm kiểm rule, lint, kiểm tham số và kiểm cấu trúc. `make results` chạy lại tất cả với seed thứ hai cùng mutation rồi ghi file kết quả. Script kiểm rule và lint không nằm trong repository này; Makefile tìm chúng ở repository bên cạnh `VLSIT_CODEX_CLAUDE_SKILLS`, rồi ở `~/.claude/skills`, hoặc ở thư mục chỉ định bằng `SKILL=`.

```sh
make verify
make all
make results
make all SKILL=<folder of vlsit_rtl_check.py>
make help
```

Test specification / Đặc tả kiểm tra: [APB2TLUL_Bridge_Design_Specification.md](spec/APB2TLUL_Bridge_Design_Specification.md), sections 15 and 19 / mục 15 và 19.

### 6.3 Test suite summary / Tóm tắt test suite

| Test group / Nhóm test | Purpose / Mục đích | Tests / Số test | Pass | Fail | Evidence / Bằng chứng |
|---|---|---|---|---|---|
| Simulation / Mô phỏng | Five configurations, seeds 1 and 7, 42 protocol assertions / Năm cấu hình, seed 1 và 7, 42 protocol assertion | 10 | 10 | 0 | [test_results.md](verification/docs/test_results.md) |
| Parameter test / Kiểm tham số | Legal and illegal parameter sets / Bộ tham số hợp lệ và không hợp lệ | 38 | 38 | 0 | [test_results.md](verification/docs/test_results.md) |
| Structure check / Kiểm cấu trúc | Reset, clock, flip-flop outputs, synchronizer / Reset, clock, ngõ ra flip-flop, bộ đồng bộ | 5 | 5 | 0 | [test_results.md](verification/docs/test_results.md) |
| Mutation run / Mutation | Faulty copies of the RTL that the checks must detect / Bản RTL cố ý sai mà bộ kiểm tra phải phát hiện | 45 | 45 | 0 | [test_results.md](verification/docs/test_results.md) |

### 6.4 Coverage results / Kết quả coverage

| Metric / Chỉ số | Result / Kết quả | Target / Mục tiêu | Report and date / Báo cáo và ngày |
|---|---|---|---|
| Functional, base, intg, intg_narrow | 93 of 93 bins (100 %) | 100 % | [test_results.md](verification/docs/test_results.md), 2027-01-01 |
| Functional, narrow, wide | 91 of 91 bins (100 %) | 100 % | [test_results.md](verification/docs/test_results.md), 2027-01-01 |
| Line, branch, toggle | Not available / Chưa có | Not set / Chưa đặt | Not measured by the simulation flow / Luồng mô phỏng không đo |

## 7. Documents / Tài liệu

| Document / Tài liệu | Content / Nội dung |
|---|---|
| [APB2TLUL_Bridge_Design_Specification.md](spec/APB2TLUL_Bridge_Design_Specification.md) | Design specification v0.2 / Đặc tả thiết kế v0.2 |
| [m_apb_tlul_bridge.sdc](sdc/m_apb_tlul_bridge.sdc) | Timing constraint template / Mẫu ràng buộc timing |
| [test_results.md](verification/docs/test_results.md) | Results, tool versions and source hashes / Kết quả, phiên bản công cụ và hash của mã nguồn |
| [verificationREADME.md](verification/docs/verificationREADME.md) | Verification notes / Ghi chú verification |
| [VLSIT_APB2TLUL_BRIDGE_BUG_REPORT.md](spec/VLSIT_APB2TLUL_BRIDGE_BUG_REPORT.md) | Summary of all bugs / Tổng hợp bug |
| [vlsit_spec_2026-12-26.md](review/vlsit_spec_2026-12-26.md) | Specification review / Review đặc tả |
| [vlsit_impl_2026-12-26.md](review/vlsit_impl_2026-12-26.md) | Implementation review / Review RTL |
| [design_process_log.md](spec/design_process_log.md) | Decisions and changes by date / Quyết định và thay đổi theo ngày |
| [reference_ip_log.md](research/reference_ip_log.md) | Reference IP research / Nghiên cứu IP tham khảo |
| [LICENSE](LICENSE) | Apache License 2.0 and tapeout contact request / Apache License 2.0 và đề nghị liên hệ khi tapeout |

External standards / Chuẩn bên ngoài: Arm AMBA APB IHI 0024 Issue D, OpenTitan TL-UL, IEEE 1800-2017.

## 8. Author and revision / Tác giả và phiên bản

**Author / Tác giả:** Nguyen Quan and Claude, VLSI Technology ([VLSIT_RTL_Generator_AI_Model](https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model))

| Revision / Phiên bản | Date / Ngày | Description / Nội dung |
|---|---|---|
| 0.2 | 2026-12-27 | Clock target 600 MHz, shorter `reg_a_valid` path with unchanged behavior, new block and state diagrams / Mục tiêu clock 600 MHz, đường `reg_a_valid` ngắn hơn với hành vi không đổi, sơ đồ khối và sơ đồ trạng thái mới |
| 0.2 | 2026-12-26 | PPROT filter, bus integrity, fixes of the review bugs / Bộ lọc PPROT, bus integrity, sửa các bug của lần review |
| 0.1 | 2026-11-16 | First release / Bản phát hành đầu |
