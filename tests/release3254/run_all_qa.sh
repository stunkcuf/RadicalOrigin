#!/bin/bash
set -e
for pair in 'salvager_mastery salvager-mastery' 'salvage_sweep sweep' 'salvage_sorter salvage-sorter' 'field_salvager salvager' 'northern_evacuation northern-evacuation' 'first_journey firstjourney'; do
 read -r suite prefix <<< "$pair"
 release3254/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
