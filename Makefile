# 009_APB2TLUL_Bridge - RTL rule check, lint and self-checking simulation.
#
#   make verify        the five simulation configurations; needs only Icarus Verilog
#   make all           rule check, lint, simulations, parameter test and structure check
#   make results       everything, also seed 7 and the mutation run; writes verification/docs/test_results.md
#   make sim SEED=7 N=2000     another random seed and more random transfers
#   make help          every target and option
#
# Needs GNU make with a POSIX shell (Linux, or MSYS2 / Git Bash on Windows). The OSS CAD Suite
# contains Icarus Verilog, Verilator, slang and Yosys. The targets check and lint also need Python 3 and
# the scripts of the skill vlsit-rtl-generator (option SKILL). Every target returns non-zero when it fails.

.DEFAULT_GOAL := help

# Put OSS CAD Suite bin/ and lib/ on PATH when the folder exists, so the tools find their DLLs.
OSSCAD   ?= C:/Tools/oss-cad-suite
ifneq ($(wildcard $(OSSCAD)/bin),)
  OSSCAD_P := $(or $(shell cygpath -u "$(OSSCAD)" 2>/dev/null),$(OSSCAD))
  PATHSEP  := $(if $(findstring ;,$(PATH)),;,:)
  export PATH := $(OSSCAD_P)/bin$(PATHSEP)$(OSSCAD_P)/lib$(PATHSEP)$(PATH)
endif

IVERILOG ?= iverilog
VVP      ?= vvp
# "python" can be only a Microsoft Store stub on Windows, so the Python of the suite comes first.
PYTHON   ?= $(or $(wildcard $(OSSCAD)/lib/python3.exe),python3)

# Script folder of the skill: the sibling repository, then the skill folder of the user.
SKILL_REL := skills/vlsit-rtl-generator/scripts
SKILL    ?= $(firstword $(wildcard ../../VLSIT_CODEX_CLAUDE_SKILLS/.claude/$(SKILL_REL) \
              $(or $(shell cygpath -m -F 40 2>/dev/null),$(HOME))/.claude/$(SKILL_REL)))

TOP      := m_apb_tlul_bridge
TB_TOP   := tb_apb_tlul_bridge
FLIST    := rtl/filelist.f
RTL_SRCS := $(addprefix rtl/,$(shell sed -n 's/\r$$//; /^[^\#].*\.sv$$/p' $(FLIST)))
TB_SRCS  := verification/tests/verificationapb_tlul_protocol_assertions.sv \
            verification/env/apb_tlul_param_chk.sv verification/env/apb_tlul_coverage.sv \
            verification/env/verificationtb_apb_tlul_bridge.sv
# Simulation configurations; verification/tests/common.py holds the same list.
SIMS     := sim-base sim-narrow sim-wide sim-intg sim-intg-narrow
PAR_base        :=
PAR_narrow      := ADDR_W=16 SRC_W=1 SRC_ID=1 PPROT_CHK=1
PAR_wide        := SRC_ID=90 A_USER_W=16 D_SINK_W=4 D_USER_W=32 PPROT_CHK=2
PAR_intg        := INTG_EN=1 A_USER_W=23 D_USER_W=14
PAR_intg-narrow := INTG_EN=1 A_USER_W=18 ADDR_W=16

BUILD    := build
SANITY   ?= verification/tests/sanity
SEED     ?= 1
N        ?= 400
JOBS     ?= 4
export JOBS

# The Windows build of iverilog stops when TMP/TEMP name a missing folder, so build/ is used.
$(SIMS): export TMP    := $(or $(shell cygpath -m "$(CURDIR)/$(BUILD)" 2>/dev/null),$(CURDIR)/$(BUILD))
$(SIMS): export TEMP   := $(or $(shell cygpath -m "$(CURDIR)/$(BUILD)" 2>/dev/null),$(CURDIR)/$(BUILD))

.PHONY: help all check rule lint verify sim $(SIMS) param struct mutation results clean need-skill

help:
	@echo "make verify      the five simulation configurations (needs only Icarus Verilog)"
	@echo "make all         check, lint, verify, param and struct"
	@echo "make check       VLSIT RTL rule check (also: make rule)"
	@echo "make lint        Verilator and slang lint"
	@echo "make sim         testbench, default parameters (also: make sim-base)"
	@echo "make sim-narrow  testbench, $(PAR_narrow)"
	@echo "make sim-wide    testbench, $(PAR_wide)"
	@echo "make sim-intg    testbench, $(PAR_intg)"
	@echo "make sim-intg-narrow  testbench, $(PAR_intg-narrow)"
	@echo "make param       legal and illegal parameter sets (Icarus Verilog and slang)"
	@echo "make struct      netlist checks: reset, clock, outputs, synchronizer (Yosys)"
	@echo "make mutation    faulty copies of the RTL must be detected"
	@echo "make results     all, seed 7 and mutation; writes verification/docs/test_results.md"
	@echo "make clean       remove $(BUILD)/"
	@echo "Logs and reports go to $(SANITY)/"
	@echo "Options: SEED N JOBS OSSCAD PYTHON SKILL SANITY"

all: check lint verify param struct
	@echo "ALL CHECKS PASSED (results in $(SANITY)/)"

verify: $(SIMS)

sim: sim-base

$(BUILD) $(SANITY):
	@mkdir -p $@

need-skill:
	@test -f "$(SKILL)/vlsit_rtl_check.py" || { \
	  echo "ERROR: scripts of vlsit-rtl-generator not found; run make with SKILL=<folder of vlsit_rtl_check.py>"; exit 2; }

check rule: need-skill | $(SANITY)
	"$(PYTHON)" "$(SKILL)/vlsit_rtl_check.py" check rtl --report $(SANITY)/rtl_check_report.md > $(SANITY)/rtl_check_run.log 2>&1; rc=$$?; cat $(SANITY)/rtl_check_run.log; exit $$rc

# The lint script cannot set a parameter, so the branch PARA_INTG_EN=1 calls the tools directly.
lint_intg = log=$(SANITY)/lint_$(1)_intg.log; $(2) > $$log 2>&1; rc=$$?; w=$$(grep -ciE 'warning[-:]' $$log); \
  if [ $$rc -eq 0 ] && [ $$w -eq 0 ]; then r=PASS; else r=FAIL; cat $$log; fi; \
  echo "RESULT: $$r ($$w warnings)" | tee -a $$log; [ $$r = PASS ]

# The lint script does not accept the comment lines of the filelist, so it gets a plain list.
lint: need-skill | $(BUILD) $(SANITY)
	@printf '%s\n' $(addprefix ../,$(RTL_SRCS)) > $(BUILD)/lint.f
	@rm -f $(SANITY)/lint_verilator.log $(SANITY)/lint_slang.log
	"$(PYTHON)" "$(SKILL)/vlsit_lint_rtl.py" lint $(BUILD)/lint.f --top $(TOP) --tool verilator --log $(SANITY)/lint_verilator.log > $(SANITY)/lint_verilator_run.log 2>&1; rc=$$?; cat $(SANITY)/lint_verilator_run.log; exit $$rc
	"$(PYTHON)" "$(SKILL)/vlsit_lint_rtl.py" lint $(BUILD)/lint.f --top $(TOP) --tool slang --log $(SANITY)/lint_slang.log > $(SANITY)/lint_slang_run.log 2>&1; rc=$$?; cat $(SANITY)/lint_slang_run.log; exit $$rc
	@$(call lint_intg,verilator,verilator --lint-only -Wall -GPARA_INTG_EN=1 -GPARA_A_USER_W=23 --top-module $(TOP) $(RTL_SRCS))
	@$(call lint_intg,slang,slang -Wextra -GPARA_INTG_EN=1 -GPARA_A_USER_W=23 --top $(TOP) $(RTL_SRCS))

$(SIMS): sim-%: | $(BUILD) $(SANITY)
	$(IVERILOG) -g2012 -s $(TB_TOP) $(addprefix -P$(TB_TOP).PARA_,$(PAR_$*)) -o $(BUILD)/sim_$*.vvp $(RTL_SRCS) $(TB_SRCS)
	@log=$(SANITY)/sim_$(subst -,_,$*).log; $(VVP) $(BUILD)/sim_$*.vvp +SEED=$(SEED) +N=$(N) > $$log 2>&1; rc=$$?; cat $$log; exit $$rc

param struct mutation: | $(BUILD) $(SANITY)
	@"$(PYTHON)" verification/tests/$(SCRIPT) > $(SANITY)/$@.log 2>&1; rc=$$?; cat $(SANITY)/$@.log; exit $$rc
param:    SCRIPT := run_param_test.py
struct:   SCRIPT := check_structure.py
mutation: SCRIPT := run_mutation.py

results:
	@rm -rf $(SANITY)/seed7
	@$(MAKE) --no-print-directory all
	@$(MAKE) --no-print-directory verify SEED=7 N=2000 SANITY=$(SANITY)/seed7
	@$(MAKE) --no-print-directory mutation
	@cp $(SANITY)/rtl_check_report.md verification/docs/tests__sanityrtl_check_report.md
	@"$(PYTHON)" verification/tests/collect_results.py $(SANITY)

clean:
	@rm -rf $(BUILD)
