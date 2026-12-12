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
printf '\n\033[31;7m%s\n  PLAY TETRIS.SH !  \n%s\033[0m\n\n' "$title_space" "$title_space"

init_input
init_fifo

input_proc < /dev/tty > /dev/null &
input_pid=$!

gravity_proc > /dev/null &
ticker_pid=$!

exec 3< "$fifo"

clear
init_matrix
reset_ctrl
draw_matrix

draw_matrix_rows 1 20
draw_ctrl_block

while IFS= read -r type <&3; do
    case $type in
        G)
            update_ctrl_block_y
            redraw_dot
            draw_ctrl_block
            ;;
        K*)
            handle_input "${type#K}"
            ;;
    esac
done
