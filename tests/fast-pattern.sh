#!/usr/bin/env bash

GREP_BIN="bin/grep"
GPU_GREP_BIN="bin/grep-gpu -X gpunfa"

CPU_OUT="cpu.txt"
GPU_OUT="gpu.txt"
CSV_OUT="results.csv"

TEST_FILES=(
  "grep-dataset/wiki_slices/wiki_1M.xml"
  "grep-dataset/wiki_slices/wiki_2M.xml"
  "grep-dataset/wiki_slices/wiki_4M.xml"
  "grep-dataset/wiki_slices/wiki_8M.xml"
  "grep-dataset/wiki_slices/wiki_16M.xml"
  "grep-dataset/wiki_slices/wiki_32M.xml"
  "grep-dataset/wiki_slices/wiki_64M.xml"
  "grep-dataset/wiki_slices/wiki_128M.xml"
  "grep-dataset/wiki_slices/wiki_256M.xml"
  "grep-dataset/wiki_slices/wiki_512M.xml"
  "grep-dataset/linux-7.3.9/tools" # this is a dir
  "grep-dataset/dna"
  "grep-dataset/enwik8"
  "grep-dataset/enwik9"
)

PATTERN_FILES=(
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/07_wiki_slices_regex.txt"
  "grep-patterns/01_linux_100mb_regex.txt"
  "grep-patterns/06_dna_pizzachili_regex.txt"
  "grep-patterns/03_enwik8_100mb_regex.txt"
  "grep-patterns/04_enwik9_1gb_regex.txt"
)

SPECIAL_FLAGS=(
  ""
  ""
  ""
  ""
  ""
  ""
  ""
  ""
  ""
  ""
  "-r"
  ""
  ""
  ""
)

now_ms() {
  local t="${EPOCHREALTIME/./}"
  # EPOCHREALTIME has 6 fractional digits (microseconds); divide by 1000 for ms
  printf '%s' "$(( 10#$t / 1000 ))"
}

csv_escape() {
  local s="$1"
  # Double any existing double quotes
  s="${s//\"/\"\"}"
  # Wrap in double quotes if it contains a comma, quote, or newline
  if [[ "$s" == *[,\"$'\n']* ]]; then
    printf '"%s"' "$s"
  else
    printf '%s' "$s"
  fi
}

log_pair() {
  local pattern_label="$1"
  local tested_file_label="$2"
  local cpu_ms="$3"
  local gpu_ms="$4"
  local status="$5"
  local run_id="$RANDOM$RANDOM"
  local escaped_pat
  local escaped_file

  escaped_pat="$(csv_escape "$pattern_label")"
  escaped_file="$(csv_escape "$tested_file_label")"

  printf '%s,%s,%s,%s,%s,%s\n' "$run_id" "grep" "$escaped_pat" "$escaped_file" "$cpu_ms" "$status" >> "$CSV_OUT"
  printf '%s,%s,%s,%s,%s,%s\n' "$run_id" "grep-gpu" "$escaped_pat" "$escaped_file" "$gpu_ms" "$status" >> "$CSV_OUT"
}

for i in "${!TEST_FILES[@]}"; do
  test_file="${TEST_FILES[$i]}"
  pat_file="${PATTERN_FILES[$i]}"
  extra_flag="${SPECIAL_FLAGS[$i]}"
  file_label="$(basename "$test_file")"
    
  # to warm the RAM up
  $GREP_BIN $extra_flag "fica" "$test_file" | cat > /dev/null

  # 1. Each pattern in pattern file individually
  while IFS= read -r pat || [[ -n "$pat" ]]; do
    [[ -z "$pat" ]] && continue
    
    start_ms=$(now_ms)
    $GREP_BIN $extra_flag "$pat" "$test_file" > "$CPU_OUT"
    end_ms=$(now_ms)
    cpu_ms=$(( end_ms - start_ms ))

    start_ms=$(now_ms)
    $GPU_GREP_BIN $extra_flag "$pat" "$test_file" > "$GPU_OUT"
    end_ms=$(now_ms)
    gpu_ms=$(( end_ms - start_ms ))

    if cmp -s "$CPU_OUT" "$GPU_OUT"; then
      status="PASS"
    else
      status="FAIL"
    fi

    log_pair "$pat" "$file_label" "$cpu_ms" "$gpu_ms" "$status"
  done < "$pat_file"

  # 2. Whole pattern file at once
  start_ms=$(now_ms)
  $GREP_BIN $extra_flag -f "$pat_file" "$test_file" > "$CPU_OUT"
  end_ms=$(now_ms)
  cpu_ms=$(( end_ms - start_ms ))

  start_ms=$(now_ms)
  $GPU_GREP_BIN $extra_flag -f "$pat_file" "$test_file" > "$GPU_OUT"
  end_ms=$(now_ms)
  gpu_ms=$(( end_ms - start_ms ))

  if cmp -s "$CPU_OUT" "$GPU_OUT"; then
    status="PASS"
  else
    status="FAIL"
  fi

  log_pair "$(basename "$pat_file")" "$file_label" "$cpu_ms" "$gpu_ms" "$status"
done
