#!/bin/bash
set -e
for pair in 'wrist_apex wrist-apex' 'wrist_mastery mastery' 'wrist_modules wrist' 'grove_field_press grove-press' 'attuned_triads triad' 'guild_caravans guild-caravans' 'first_journey firstjourney'; do
 read -r suite prefix <<< "$pair"
 release3248/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
