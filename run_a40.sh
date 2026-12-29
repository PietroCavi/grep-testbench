#!/bin/bash
#SBATCH --job-name=grep-tests
#SBATCH --partition=edu_a40
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --gres=gpu:1
#SBATCH --mem=32G
#SBATCH --time=04:00:00
#SBATCH --output=all-tests_%j.log
#SBATCH --mail-type=END,FAIL
#SBATCH --mail-user=s354612@studenti.polito.it

module purge
module load nvhpc-hpcx-cuda13/25.11
module load gcc/12.4.0

SRC="$HOME/s354612/grep-testbench"
DST="${SCRATCH_FLASH:?SCRATCH_FLASH is not set}/grep-testbench"
OUT="$SRC/results/$SLURM_JOB_ID"

echo "NVCC=$(which nvcc)"
nvcc --version

# 1. copy to scratch (only new or changed files after the first time)
mkdir -p "$DST" "$OUT" || exit 1
rsync -a --exclude=/results/ --exclude='all-tests_*.log' "$SRC/" "$DST/" || exit 1

# 2. configure for the new location
(cd "$DST/grep" && ./configure CC=gcc CPP=cpp) || exit 1
(cd "$DST/grep-gpu" && ./configure CC=gcc CPP=cpp NVCC="$(which nvcc)") || exit 1

# 3. build and test, stopping early enough to save the results
cd "$DST" || exit 1
timeout 230m make all-tests NVCC="$(which nvcc)"
status=$?

# 4. copy the results back home
cp tests/results.csv "$OUT/"
echo "make exit status: $status, results in $OUT"
exit $status

