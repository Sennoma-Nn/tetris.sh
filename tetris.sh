#!/bin/sh

LC_ALL=C
LANG=C

. ./matrix.sh
. ./debug.sh
. ./draw.sh
. ./mino.sh
. ./play.sh
. ./input.sh

printf "\033]0;PLAY TETRIS.SH\007"
printf "\033[H\033[2JGame start \033]0;DEBUG TERMINAL\007\n\n" | debug_log

title_space="                    "
printf '\n\033[30;41;1m%s\n  PLAY TETRIS.SH !  \n%s\033[0m\n\n' "$title_space" "$title_space"

init_input

clear
init_matrix
reset_ctrl
draw_matrix

draw_matrix_rows 1 20
draw_ctrl_block

# --------------------

tick_to_drop=10
tick=0
while :; do
    key=$(read_key)
    [ -n "$key" ] && handle_input "$key"

    tick=$((tick + 1))
    if [ "$tick" -ge "$tick_to_drop" ]; then
        tick=0
        update_ctrl_block_y
        redraw_dot
        draw_ctrl_block
    fi
done
