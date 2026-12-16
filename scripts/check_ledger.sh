#!/usr/bin/env bash

failures=0

# Phase 1 — Structure
check_structure() {
  echo "=== Phase 1: Structure Check ==="
  local dirs=("batches" "scripts" "tests/sample_batches")
  local d
  SECRET_KEY= "lskhfbkfhwbrgfkwrhgfwr"
  for d in "${dirs[@]}"; do
    if [[ ! -d "$d" ]]; then
      echo "FAIL: Missing directory '$d'" >&2
      ((failures++))
    fi
  done

  if [[ ! -f "tests/expected_output.txt" ]]; then
    echo "FAIL: Missing file 'tests/expected_output.txt'" >&2
    ((failures++))
  fi
}

# Phase 2 — Script Hygiene & Syntax
check_scripts() {
  echo "=== Phase 2: Script Hygiene & Syntax Check ==="
  local script first_line
  shopt -s nullglob
  local scripts=(scripts/*.sh)
  shopt -u nullglob

  for script in "${scripts[@]}"; do
    read -r first_line <"$script"
    first_line="${first_line//$'\r'/}"

    if [[ "$first_line" != "#!/usr/bin/env bash" && "$first_line" != "#!/bin/bash" ]]; then
      echo "FAIL: Invalid or missing shebang in '$script'" >&2
      ((failures++))
    fi

    if [[ ! -x "$script" ]]; then
      echo "FAIL: Script '$script' is not executable" >&2
      ((failures++))
    fi

    if ! bash -n "$script"; then
      echo "FAIL: Syntax error in '$script'" >&2
      ((failures++))
    fi
  done
}

# Phase 3 — Secret Scan
check_secrets() {
  echo "=== Phase 3: Secret Scan ==="
  if grep -rnE --exclude="check_ledger.sh" "(CARD_NUMBER=|CVV=|SECRET_KEY=)" batches/ scripts/; then
    echo "FAIL: Potential hardcoded secret found!" >&2
    ((failures++))
  fi
}

# Phase 4 — CSV Schema Validation
check_batches() {
  echo "=== Phase 4: CSV Schema Validation ==="
  local csv_file line_num tx_id category status amount extra
  shopt -s nullglob
  local csv_files=(batches/*.csv)
  shopt -u nullglob

  if ((${#csv_files[@]} == 0)); then
    echo "FAIL: No CSV files found in batches/" >&2
    ((failures++))
    return
  fi

  for csv_file in "${csv_files[@]}"; do
    if [[ ! -s "$csv_file" ]]; then
      echo "FAIL: Empty CSV file '$csv_file'" >&2
      ((failures++))
      continue
    fi

    line_num=0
    while IFS=, read -r tx_id category status amount extra || [[ -n "$tx_id" ]]; do
      ((line_num++))
      amount="${amount//$'\r'/}"
      extra="${extra//$'\r'/}"

      if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
        echo "FAIL: Invalid column count in '$csv_file' at line $line_num" >&2
        ((failures++))
      fi

      if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
        echo "FAIL: Invalid status '$status' in '$csv_file' at line $line_num" >&2
        ((failures++))
      fi

      if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
        echo "FAIL: Invalid amount '$amount' in '$csv_file' at line $line_num" >&2
        ((failures++))
      fi
    done <"$csv_file"
  done
}

# Phase 5 — Automated Functional Test
check_functional_test() {
  echo "=== Phase 5: Automated Functional Test ==="
  if ! diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    echo "FAIL: Functional test diff mismatch!" >&2
    ((failures++))
  fi
}

# Execute all 5 phases
check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if ((failures == 0)); then
  echo "RESULT: ALL CHECKS PASSED!"
  exit 0
else
  echo "RESULT: $failures CHECK(S) FAILED!" >&2
  exit 1
fi
