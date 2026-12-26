#!/bin/bash
set -e
for pair in 'salvage_sorter salvage-sorter' 'basin_watch basin-watch' 'salvage_sweep sweep' 'champion_cache cache' 'guild_caravans guild-caravans' 'first_journey firstjourney'; do
 read -r suite prefix <<< "$pair"
 release3250/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
