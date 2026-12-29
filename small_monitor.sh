while true; do
  sleep 10
  clear
  wc -l $SCRATCH_FLASH/grep-testbench/tests/results.csv
  
  printf 'PASS: %s\n' "$(grep -c ',PASS$' $SCRATCH_FLASH/grep-testbench/tests/results.csv || true)"
  printf 'FAIL: %s\n' "$(grep -c ',FAIL$' $SCRATCH_FLASH/grep-testbench/tests/results.csv || true)"
done
