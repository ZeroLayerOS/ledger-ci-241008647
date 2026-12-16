#!/usr/bin/env bash
target_dir="${1:-batches}"
maintainer_id="241008647"
high_value_limit=850

SECRET_KEY=abc123
# 4. Validate directory exists and contains at least one .csv file
if [[ ! -d "$target_dir" ]]; then
  echo "Error: Directory '$target_dir' does not exist." >&2
  exit 1
fi

shopt -s nullglob
csv_files=("$target_dir"/*.csv)
shopt -u nullglob

if ((${#csv_files[@]} == 0)); then
  echo "Error: No .csv files found in '$target_dir'." >&2
  exit 1
fi

# Initialize counters and associative arrays
total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0

declare -A cat_tx
declare -A cat_approved
declare -A cat_issues

# 5. Loop over all .csv files and process line-by-line
for filepath in "${csv_files[@]}"; do
  while IFS=, read -r tx_id category status amount; do
    # Skip empty lines or carriage returns if any
    amount="${amount//$'\r'/}"
    [[ -z "$tx_id" ]] && continue

    ((total_tx++))
    ((cat_tx["$category"]++))

    # Ensure keys exist in associative arrays with default 0
    cat_approved["$category"]=${cat_approved["$category"]:-0}
    cat_issues["$category"]=${cat_issues["$category"]:-0}

    if [[ "$status" == "APPROVED" ]]; then
      ((approved_volume += amount))
      ((cat_approved["$category"] += amount))
    elif [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then
      ((total_issues++))
      ((cat_issues["$category"]++))
    fi

    if ((amount > high_value_limit)); then
      ((high_value_tx++))
    fi
  done <"$filepath"
done

# 6. Output the Markdown report matching tests/expected_output.txt
echo "# Payment Ledger Audit Report"
echo "-Maintainer ID: $maintainer_id"
echo "-Total Transactions: $total_tx"
echo "-Approved Volume: \$$approved_volume"
echo "-Flagged or Declined: $total_issues"
echo "-High-Value Transactions (>$high_value_limit): $high_value_tx"
echo ""
echo "## Breakdown by Category"

for cat in "${!cat_tx[@]}"; do
  issues=${cat_issues["$cat"]:-0}
  approved=${cat_approved["$cat"]:-0}
  count=${cat_tx["$cat"]}

  if ((issues > 0)); then
    badge="[REVIEW]"
  else
    badge="[CLEAR]"
  fi

  echo "-$cat: $count transactions (\$$approved approved, $issues issues) $badge"
done | sort
