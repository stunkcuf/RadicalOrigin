#!/bin/bash
set -e
for pair in 'attuned_triads triad' 'set_mastery set-mastery' 'charm_ascension charm-ascension' 'adventure_loadouts adventure-loadout' 'relic_mastery relic-mastery' 'first_journey firstjourney' 'lantern_return lantern' 'quartermaster_mastery quartermaster-mastery' 'resumable_story resumable-story' 'shelterweave shelterweave'; do
 read -r suite prefix <<< "$pair"
 release3245/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
