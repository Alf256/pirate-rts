#!/bin/bash
cd ${GAME:-/home/user/pirate-rts}
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
timeout ${T:-170} xvfb-run -a -s "-screen 0 1920x1080x24" scripts/godot.sh --rendering-method forward_plus --audio-driver Dummy --resolution ${RES:-1920x1080} --fixed-fps 5 -s /home/user/scratch/shoot.gd -- "$@" 2>&1 | grep "^ok\|ERROR\|SCRIPT\|rror\|at: \|port" | grep -v "leaked\|cleanup\|servers/\|core/\|resources still" | tail -${TAIL:-25}
