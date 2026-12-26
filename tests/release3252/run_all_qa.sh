#!/bin/bash
set -e
for pair in 'alchemy_mastery alchemy-mastery' 'field_alchemy alchemy' 'basin_repair basin-repair' 'salvage_sorter salvage-sorter' 'first_journey firstjourney' 'wrist_apex wrist-apex' 'grove_field_press grove-press'; do
 read -r suite prefix <<< "$pair"
 release3252/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
