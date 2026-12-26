# 009_APB2TLUL_Bridge Specification Index

## Purpose / Mục đích

This index points to the key specification files and explains the important artifacts and subdirectories. It is not a complete file inventory.

README này dẫn tới các tài liệu đặc tả chính và giải thích chức năng các tệp, thư mục quan trọng. Đây không phải danh sách toàn bộ tệp.

## Key specification documents / Tài liệu đặc tả chính

- [APB2TLUL_Bridge_Design_Specification.md](APB2TLUL_Bridge_Design_Specification.md) — Detailed design specification and behavioral requirements. / Đặc tả thiết kế chi tiết và yêu cầu hành vi.

## CSR and register artifacts / Tài liệu CSR và thanh ghi

- No separate CSR/register map artifact was identified. / Không tìm thấy tài liệu CSR/bản đồ thanh ghi riêng.

## Block diagrams and key figures / Sơ đồ khối và hình chính

- `figures/block_diagram*.*` — Block diagrams of the top, `m_apb_if` and `m_tlul_if` (version 0.2): JSON description, editable `.drawio` source and SVG. / Sơ đồ khối của top, `m_apb_if` và `m_tlul_if` (bản 0.2): mô tả JSON, nguồn `.drawio` chỉnh sửa được và SVG.
- `figures/fsm_apb.*`, `figures/fsm_tlul.*` — State diagrams of the two FSMs, same three formats. / Sơ đồ trạng thái của hai FSM, cùng ba định dạng.
- Nine waveforms, each as a WaveDrom source (`.json`) and a rendering (`.svg`) with the same name. / Chín waveform, mỗi hình có nguồn WaveDrom (`.json`) và hình render (`.svg`) cùng tên.

## Other important directories / Thư mục quan trọng khác

- No additional specification subdirectories are currently present. / Hiện không có thư mục con đặc tả quan trọng khác.

## Figure location rule / Quy tắc vị trí hình

All specification diagrams, FSM diagrams, waveform sources, and their renderings belong under `spec/figures/`. Keep the editable draw.io source together with its related renderings and source data. This README describes only the key artifacts; it does not claim that a design or verification flow has passed.

Mọi sơ đồ đặc tả, sơ đồ FSM, nguồn waveform và hình đã render phải nằm dưới `spec/figures/`. Đặt file draw.io có thể chỉnh sửa cạnh hình render và dữ liệu nguồn liên quan. README này chỉ mô tả tài liệu chính, không xác nhận design hay verification đã PASS.
