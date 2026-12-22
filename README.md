# Payment Ledger Auditor

A pure Bash tool that audits payment transaction batches and generates a Markdown report, guarded by a hand-written CI pipeline on GitHub Actions.

## Features

- Aggregates all CSV batches into a single audit report
- Tracks approved volume, flagged/declined and high-value transactions (> 850)
- Per-category breakdown with `[CLEAR]` / `[REVIEW]` badges
- 5-phase validation script with no third-party CI linters or test frameworks

## Requirements

- Bash 4.0+ (associative arrays)
- Standard Unix tools: `grep`, `diff`, `sort`

## Usage

```bash
# Audit the default batches/ directory
./scripts/generate_ledger.sh

# Audit another directory
./scripts/generate_ledger.sh path/to/batches

# Run all checks locally
./scripts/check_ledger.sh
```

## Input Format

CSV files with no header row:

```
tx_id,category,status,amount
```

| Field      | Rule                                |
|------------|-------------------------------------|
| `tx_id`    | Required                            |
| `category` | Required                            |
| `status`   | `APPROVED`, `DECLINED` or `FLAGGED` |
| `amount`   | Non-negative integer                |

## CI Pipeline

| Phase | Check |
|-------|-------|
| 1. Structure | Required directories and files exist |
| 2. Script hygiene | Shebang, executable bit, `bash -n` syntax |
| 3. Secret scan | No hardcoded `CARD_NUMBER=`, `CVV=`, `SECRET_KEY=` |
| 4. Schema | CSV columns, status and amount are valid |
| 5. Functional test | Report matches `tests/expected_output.txt` |

The workflow runs on every push and pull request to `main`. A GitHub Ruleset requires it to pass before merging.

## Project Structure

```
.
├── .github/workflows/ci.yml
├── batches/                 # Transaction data
├── scripts/
│   ├── check_ledger.sh      # Validation pipeline
│   └── generate_ledger.sh   # Report generator
└── tests/
    ├── expected_output.txt
    └── sample_batches/
```
