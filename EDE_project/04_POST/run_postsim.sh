#!/bin/bash
# Stage 5: Post-layout Gate-Level Simulation
# [ACTION REQUIRED ON WORKSTATION]
# Replace <ADFP_CELL_LIB.v> with the exact -v N16ADFP cell library path
# copied from Lab 5 pr/runvcs_postsim.cmd on adfp58.

ADFP_CELL_LIB="<ADFP_CELL_LIB.v>"

cp -f ../01_RTL/PAT1.dat ../01_RTL/GOLD1.dat .
cp -f ../03_APR/EDE_pr.v ../03_APR/EDE_pr.sdf .
vcs ../01_RTL/testfixture.v EDE_pr.v -v "$ADFP_CELL_LIB" \
    +define+SDF +define+SDFFILE=\"EDE_pr.sdf\" \
    +maxdelays -negdelay +neg_tchk -full64 -R | tee postsim.log
