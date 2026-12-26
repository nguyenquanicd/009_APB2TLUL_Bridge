# 009_APB2TLUL_Bridge - RTL rule check, lint and self-checking simulation.
#
#   make verify        the three simulation configurations; needs only Icarus Verilog
#   make all           rule check, lint and the three simulation configurations
#   make sim SEED=7 N=2000     another random seed and more random transfers
#   make help          every target and option
#
# Needs GNU make with a POSIX shell (Linux, or MSYS2 / Git Bash on Windows). The OSS CAD Suite
# contains Icarus Verilog, Verilator and slang. The targets check and lint also need Python 3 and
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
            verification/env/verificationtb_apb_tlul_bridge.sv
NARROW   := -P$(TB_TOP).PARA_ADDR_W=16 -P$(TB_TOP).PARA_SRC_W=1 -P$(TB_TOP).PARA_SRC_ID=1

WIDE     := -P$(TB_TOP).PARA_SRC_ID=90 -P$(TB_TOP).PARA_A_USER_W=16 -P$(TB_TOP).PARA_D_SINK_W=4 \
            -P$(TB_TOP).PARA_D_USER_W=32

BUILD    := build
SANITY   ?= verification/tests/sanity
SEED     ?= 1
N        ?= 400

# The Windows build of iverilog stops when TMP/TEMP name a missing folder, so build/ is used.
sim sim-narrow sim-wide: export TMP    := $(or $(shell cygpath -m "$(CURDIR)/$(BUILD)" 2>/dev/null),$(CURDIR)/$(BUILD))
sim sim-narrow sim-wide: export TEMP   := $(or $(shell cygpath -m "$(CURDIR)/$(BUILD)" 2>/dev/null),$(CURDIR)/$(BUILD))

.PHONY: help all check rule lint verify sim sim-narrow sim-wide clean need-skill

help:
	@echo "make verify      sim, sim-narrow and sim-wide (needs only Icarus Verilog)"
	@echo "make all         check, lint and verify"
	@echo "make check       VLSIT RTL rule check (also: make rule)"
	@echo "make lint        Verilator and slang lint"
	@echo "make sim         testbench, default parameters"
	@echo "make sim-narrow  testbench, PARA_ADDR_W=16 PARA_SRC_W=1 PARA_SRC_ID=1"
	@echo "make sim-wide    testbench, PARA_SRC_ID=90 PARA_A_USER_W=16 PARA_D_SINK_W=4 PARA_D_USER_W=32"
	@echo "make clean       remove $(BUILD)/"
	@echo "Logs and reports go to $(SANITY)/"
	@echo "Options: SEED N OSSCAD PYTHON SKILL SANITY"

all: check lint verify
	@echo "ALL CHECKS PASSED (results in $(SANITY)/)"

verify: sim sim-narrow sim-wide

$(BUILD) $(SANITY):
	@mkdir -p $@

need-skill:
	@test -f "$(SKILL)/vlsit_rtl_check.py" || { \
	  echo "ERROR: scripts of vlsit-rtl-generator not found; run make with SKILL=<folder of vlsit_rtl_check.py>"; exit 2; }

check rule: need-skill | $(SANITY)
	"$(PYTHON)" "$(SKILL)/vlsit_rtl_check.py" check rtl --report $(SANITY)/rtl_check_report.md

# The lint script does not accept the comment lines of the filelist, so it gets a plain list.
lint: need-skill | $(BUILD) $(SANITY)
	@printf '%s\n' $(addprefix ../,$(RTL_SRCS)) > $(BUILD)/lint.f
	@rm -f $(SANITY)/lint_verilator.log $(SANITY)/lint_slang.log
	"$(PYTHON)" "$(SKILL)/vlsit_lint_rtl.py" lint $(BUILD)/lint.f --top $(TOP) --tool verilator --log $(SANITY)/lint_verilator.log
	"$(PYTHON)" "$(SKILL)/vlsit_lint_rtl.py" lint $(BUILD)/lint.f --top $(TOP) --tool slang --log $(SANITY)/lint_slang.log

sim: | $(BUILD) $(SANITY)
	$(IVERILOG) -g2012 -s $(TB_TOP) -o $(BUILD)/sim_default.vvp $(RTL_SRCS) $(TB_SRCS)
	@$(VVP) $(BUILD)/sim_default.vvp +SEED=$(SEED) +N=$(N) > $(SANITY)/sim_default.log 2>&1; rc=$$?; cat $(SANITY)/sim_default.log; exit $$rc

sim-narrow: | $(BUILD) $(SANITY)
	$(IVERILOG) -g2012 -s $(TB_TOP) $(NARROW) -o $(BUILD)/sim_narrow.vvp $(RTL_SRCS) $(TB_SRCS)
	@$(VVP) $(BUILD)/sim_narrow.vvp +SEED=$(SEED) +N=$(N) > $(SANITY)/sim_narrow.log 2>&1; rc=$$?; cat $(SANITY)/sim_narrow.log; exit $$rc

sim-wide: | $(BUILD) $(SANITY)
	$(IVERILOG) -g2012 -s $(TB_TOP) $(WIDE) -o $(BUILD)/sim_wide.vvp $(RTL_SRCS) $(TB_SRCS)
	@$(VVP) $(BUILD)/sim_wide.vvp +SEED=$(SEED) +N=$(N) > $(SANITY)/sim_wide.log 2>&1; rc=$$?; cat $(SANITY)/sim_wide.log; exit $$rc

clean:
	@rm -rf $(BUILD)
