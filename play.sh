# shellcheck disable=SC2034,SC2154,SC2148

take_next() {
    [ -z "$next_block" ] && next_block=$(get_random_mino)
    ctrl_block=$next_block
    next_block=$(get_random_mino)
}

reset_ctrl() {
    take_next
    ctrl_block_info=$(get_mino_info "$ctrl_block")
    ctrl_block_dir=0
    ctrl_block_offset=$(echo "$ctrl_block_info" | cut -d: -f3)
    ctrl_block_x=$(echo "$ctrl_block_info" | cut -d: -f2 | cut -d, -f2)
    ctrl_block_y=$(echo "$ctrl_block_info" | cut -d: -f2 | cut -d, -f1)

    old_ctrl_block_x=$ctrl_block_x
    old_ctrl_block_y=$ctrl_block_y
    old_ctrl_block_dir=$ctrl_block_dir

    draw_next_block

    [ "$debug_tty" != "null" ] && {
        echo "[GAME] reset_ctrl:"
        printf "| ctrl_block:\t\t%s\n"         "$ctrl_block"
        printf "| ctrl_block_info:\t%s\n"      "$ctrl_block_info"
        printf "| ctrl_block_dir:\t%s\n"       "$ctrl_block_dir"
        printf "| ctrl_block_offset:\t%s\n"    "$ctrl_block_offset"
        printf "| ctrl_block_x:\t\t%s\n"       "$ctrl_block_x"
        printf "| ctrl_block_y:\t\t%s\n"       "$ctrl_block_y"
        echo
    } | debug_log
}

update_ctrl_block_y() {
    old_ctrl_block_x="$ctrl_block_x"
    old_ctrl_block_y="$ctrl_block_y"
    old_ctrl_block_dir="$ctrl_block_dir"

    ny=$((ctrl_block_y - 2))

    if check_space "$ctrl_block_x" "$ny" "$ctrl_block_offset" "$ctrl_block_dir"; then
        ctrl_block_y=$ny
    else
        lock_block
        clear_lines
        if [ "$lines_cleared" -gt 0 ]; then
            draw_matrix_rows "$lowest_cleared" "$highest_row"
        fi
        reset_ctrl
    fi
}

lock_block() {
    change_dir "$ctrl_block_offset" "$ctrl_block_dir"

    IFS=';' read -r coord1 coord2 coord3 coord4 << EOF
$block_coords
EOF

    for coord in "$coord1" "$coord2" "$coord3" "$coord4"; do
        IFS=',' read -r offset_x offset_y << EOF
$coord
EOF
        offset_x=${offset_x#+}
        offset_y=${offset_y#+}

        cell_x=$((ctrl_block_x + offset_x))
        cell_y=$((ctrl_block_y + offset_y))

        set_cell $((cell_x / 2)) $((cell_y / 2)) "$ctrl_block"
    done
}

check_space() {
    test_x=$1
    test_y=$2
    block_offset=$3
    direction=$4

    change_dir "$block_offset" "$direction"

    sp_rest=$block_coords
    while [ -n "$sp_rest" ]; do
        sp_coord=${sp_rest%%;*}

        case $sp_rest in
            *';'*) sp_rest=${sp_rest#*;} ;;
            *)     sp_rest= ;;
        esac

        offset_x=${sp_coord%,*}
        offset_y=${sp_coord#*,}
        offset_x=${offset_x#+}
        offset_y=${offset_y#+}

        cell_x=$((test_x + offset_x))
        cell_y=$((test_y + offset_y))

        if [ "$cell_x" -lt 2 ] || [ "$cell_x" -gt 20 ]; then
            return 1
        fi

        if [ "$cell_y" -lt 2 ] || [ "$cell_y" -gt 40 ]; then
            return 1
        fi

        cell_is_zero $((cell_x / 2)) $((cell_y / 2)) || return 1
    done

    return 0
}
