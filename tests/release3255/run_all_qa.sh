#!/bin/bash
set -e
for pair in 'crossroads_caravans crossroads-caravans' 'guild_caravans guild-caravans' 'order_forge order-forge' 'salvager_mastery salvager-mastery' 'northern_evacuation northern-evacuation' 'first_journey firstjourney'; do
 read -r suite prefix <<< "$pair"
 release3255/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
