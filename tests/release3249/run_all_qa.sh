#!/bin/bash
set -e
for pair in 'basin_watch basin-watch' 'lantern_return lantern' 'trail_report_choices trail-report' 'homebound_caravan caravan' 'guild_caravans guild-caravans' 'wrist_apex wrist-apex' 'first_journey firstjourney'; do
 read -r suite prefix <<< "$pair"
 release3249/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
