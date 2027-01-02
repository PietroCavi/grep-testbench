while true; do
  sleep 10
  clear
  wc -l tests/results.csv
  
  printf 'PASS: %s\n' "$(grep -c ',PASS$' tests/results.csv || true)"
  printf 'FAIL: %s\n' "$(grep -c ',FAIL$' tests/results.csv || true)"
done
