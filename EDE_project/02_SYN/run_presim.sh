#!/bin/bash
# Stage 3: Pre-layout Gate-Level Simulation
# [ACTION REQUIRED ON WORKSTATION]
# Replace <ADFP_CELL_LIB.v> with the exact -v N16ADFP cell library path
# copied from Lab 3/4 syn/runvcs_presim_core.cmd on adfp58.

ADFP_CELL_LIB="<ADFP_CELL_LIB.v>"

cp -f ../01_RTL/PAT1.dat ../01_RTL/GOLD1.dat .
vcs ../01_RTL/testfixture.v EDE_syn.v -v "$ADFP_CELL_LIB" \
    +define+SDF +define+SDFFILE=\"EDE_syn.sdf\" \
    +maxdelays -negdelay +neg_tchk -full64 -R | tee presim.log
