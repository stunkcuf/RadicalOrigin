#!/bin/bash
set -e
for pair in 'guild_caravans guild-caravans' 'guild_dispatch guild-dispatch' 'order_forge order-forge' 'gaia_convoy convoy' 'council_reports council-reports' 'first_journey firstjourney'; do
 read -r suite prefix <<< "$pair"
 release3247/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
