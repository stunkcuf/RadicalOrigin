#!/bin/bash
set -e
for pair in 'northern_evacuation northern-evacuation' 'basin_repair basin-repair' 'trail_report_choices trail-report' 'alchemy_mastery alchemy-mastery' 'first_journey firstjourney'; do
 read -r suite prefix <<< "$pair"
 release3253/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
