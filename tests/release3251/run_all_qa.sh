#!/bin/bash
set -e
for pair in 'basin_repair basin-repair' 'basin_watch basin-watch' 'trail_report_choices trail-report' 'salvage_sorter salvage-sorter' 'guild_caravans guild-caravans' 'first_journey firstjourney'; do
 read -r suite prefix <<< "$pair"
 release3251/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
