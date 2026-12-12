# shellcheck disable=SC2154,SC2148

matrix_x=5
matrix_y=3
dot=$(printf "\033[2m・\033[22m")
reset=$(printf "\033[0m")

next_x=34
next_y=22

draw_matrix() {
    for i in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19; do
        printf "\033[2m\033[%d;%df █\033[%d;%df█ \n" \
            $((matrix_y + i)) \
            $matrix_x \
            $((matrix_y + i)) \
            $((matrix_x + 22))
    done

    printf "\033[%dG" $matrix_x
    printf " ▀"
    printf "%.0s▀▀" 1 2 3 4 5 6 7 8 9 10
    printf "▀ \033[22m"
}

draw_block_at() {
    printf "\033[%d;%df%s" "$2" "$1" "$3"
}

draw_block() {
    x=$((matrix_x + $1))
    y=$((matrix_y + 20 - ($2 / 2)))
    text=${3:-％}

    draw_block_at "$x" "$y" "$text"
}

draw_matrix_rows() {
    first=$1
    last=$2

    loop_y=$first
    while [ "$loop_y" -le "$last" ]; do
        for loop_x in 1 2 3 4 5 6 7 8 9 10; do
            get_cell "$loop_x" "$loop_y"
            [ "$debug_tty" != "null" ] && echo "[GAME]" "$loop_x" "$loop_y" "$cell_value" | debug_log
            if [ "$cell_value" = 0 ]; then
                draw_block $((loop_x * 2)) $((loop_y * 2)) "$dot"
            else
                get_mino_color "$cell_value"
                draw_block $((loop_x * 2)) $((loop_y * 2)) "${mi_color}％$reset"
            fi
        done
        loop_y=$((loop_y + 1))
    done
}

draw_ctrl_block_to_position() {
    block_x=$1
    block_y=$2
    direction=$3
    text=$4

    change_dir "$ctrl_block_offset" "$direction"

    IFS=';' read -r coord1 coord2 coord3 coord4 << EOF
$block_coords
EOF

    for coord in "$coord1" "$coord2" "$coord3" "$coord4"; do
        IFS=',' read -r offset_x offset_y << EOF
$coord
EOF
        offset_x=${offset_x#+}
        offset_y=${offset_y#+}

        draw_x=$((block_x + offset_x))
        draw_y=$((block_y + offset_y))

        [ "$debug_tty" != "null" ] && {
            echo "[GAME] draw_ctrl_block:"
            printf "| block_x:\t%s,\tblock_y:\t%s\n" "$block_x" "$block_y"
            printf "| offset_x:\t%s,\toffset_y:\t%s\n" "$offset_x" "$offset_y"
            printf "| draw_x:\t%s,\tdraw_y:\t\t%s\n" "$draw_x" "$draw_y"
            printf "| text:\t%s\n" "$text"
            echo
        } | debug_log

        draw_block "$draw_x" "$draw_y" "$text"
    done
}

draw_ctrl_block() {
    get_mino_color "$ctrl_block"
    draw_ctrl_block_to_position "$ctrl_block_x" "$ctrl_block_y" "$ctrl_block_dir" "${mi_color}％${reset}"
}

draw_next_block() {
    n_row=$((next_y - 2))
    while [ "$n_row" -le $((next_y + 1)) ]; do
        printf "\033[%d;%df        " "$n_row" "$((next_x - 2))"
        n_row=$((n_row + 1))
    done

    case $next_block in
        Z) n_cells="0,1;1,1;1,0;2,0" ;;
        S) n_cells="1,1;2,1;0,0;1,0" ;;
        T) n_cells="0,1;1,1;2,1;1,0" ;;
        L) n_cells="0,0;0,1;1,1;2,1" ;;
        J) n_cells="0,1;1,1;2,1;2,0" ;;
        O) n_cells="1,0;2,0;1,1;2,1" ;;
        I) n_cells="0,1;1,1;2,1;3,1" ;;
        *) return 1 ;;
    esac

    get_mino_color "$next_block"
    n_text="$mi_color％$reset"

    IFS=';'
    for n_cell in $n_cells; do
        draw_block_at "$((next_x - 2 + ${n_cell%,*} * 2))" "$((next_y - ${n_cell#*,}))" "$n_text"
    done
    unset IFS
}

redraw_dot() {
    draw_ctrl_block_to_position "$old_ctrl_block_x" "$old_ctrl_block_y" "$old_ctrl_block_dir" "$dot"
}
