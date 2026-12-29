#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
swiftc -O -module-cache-path "$work/cache" Tests/Regression.swift Spendify/Domain/*/*.swift \
    Spendify/Presentation/Transactions/TransactionInputParser.swift \
    Spendify/Presentation/BudgetOverview/Styling/CurrencyFormatter.swift \
    Spendify/Presentation/{History,BudgetOverview}/*View{Model,Data}.swift -o "$work/regression"
"$work/regression"
