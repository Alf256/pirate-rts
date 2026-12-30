#!/bin/bash
cd ${GAME:-/home/user/pirate-rts}
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
# Le cache des shaders compilés dépend du processeur : un par machine.
export MESA_SHADER_CACHE_DIR=/root/.cache/mesa-$(grep -m1 flags /proc/cpuinfo | md5sum | cut -c1-8)
mkdir -p $MESA_SHADER_CACHE_DIR
timeout ${T:-170} xvfb-run -a -s "-screen 0 1920x1080x24" scripts/godot.sh --rendering-method forward_plus --audio-driver Dummy --resolution ${RES:-1920x1080} --fixed-fps 20 -s /home/user/scratch/film.gd -- "$@" 2>&1 | grep "^f \|^ok\|ERROR\|SCRIPT\|rror\|at: \|port" | grep -v "leaked\|cleanup\|servers/\|core/\|resources still" | tail -${TAIL:-25}
