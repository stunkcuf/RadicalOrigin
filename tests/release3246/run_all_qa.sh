#!/bin/bash
set -e
for pair in 'council_reports council-reports' 'allied_relief relief' 'council_envoy envoy' 'last_light_concord concord' 'sixfold_council sixfold' 'trail_report_choices trail-report' 'first_journey firstjourney' 'attuned_triads triad'; do
 read -r suite prefix <<< "$pair"
 release3246/scripts/run_qa.sh "$1" "$suite" "$prefix"
done
