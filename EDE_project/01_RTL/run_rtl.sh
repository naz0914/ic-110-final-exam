#!/bin/bash
# Stage 1: RTL Functional Simulation (relative paths, ready to run after unzip)
vcs testfixture.v EDE.v -full64 -R -debug_access+all | tee rtl_sim.log
