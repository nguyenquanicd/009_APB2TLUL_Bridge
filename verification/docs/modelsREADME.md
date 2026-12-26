# Verification models

The IP has no separate model folder. The APB Requester, the TL-UL device and the 2-FF model of the PPROT filter control are in `verification/env/verificationtb_apb_tlul_bridge.sv`. The model of the OpenTitan integrity codes is in `verification/tests/verificationapb_tlul_protocol_assertions.sv`; it uses one column per message bit, taken from the OpenTitan files, while the RTL uses one mask per check bit.
