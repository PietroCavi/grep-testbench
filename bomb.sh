#!/usr/bin/env bash
set -euo pipefail

DEST_DIR="${1:-./downloads}"
mkdir -p "$DEST_DIR"
cd "$DEST_DIR"

URL_PIZZA_CHILI_DNA="https://pizzachili.dcc.uchile.cl/texts/dna/dna.gz"
URL_ENWIK8="https://mattmahoney.net/dc/enwik8.zip"
URL_ENWIK9="https://mattmahoney.net/dc/enwik9.zip"
URL_GCF_DNA="https://ftp.ncbi.nlm.nih.gov/genomes/all/GCF/000/001/405/GCF_000001405.40_GRCh38.p14/GCF_000001405.40_GRCh38.p14_genomic.fna.gz"
URL_LINUX_7_3_9="https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.9.tar.xz"
URL_ENWIKI_25GB="https://dumps.wikimedia.org/enwiki/latest/enwiki-latest-pages-articles-multistream.xml.bz2"

download_file() {
  local name="$1"
  local url="$2"

  echo "[START] $name -> $url"
  wget -c --tries=10 --timeout=30 --waitretry=5 "$url"
  echo "[DONE]  $name"
}

download_file "dna_pizza_chili" "$URL_PIZZA_CHILI_DNA"
download_file "enwik8"          "$URL_ENWIK8"
download_file "enwik9"          "$URL_ENWIK9"
download_file "dna_gcf"         "$URL_GCF_DNA"
download_file "linux-7.3.9"     "$URL_LINUX_7_3_9"
download_file "enwiki_25gb"     "$URL_ENWIKI_25GB"

echo "[EXTRACT] dna.gz (removes archive automatically)"
gunzip -f dna.gz

echo "[EXTRACT] GCF genomic .fna.gz (removes archive automatically)"
gunzip -f GCF_000001405.40_GRCh38.p14_genomic.fna.gz

echo "[EXTRACT] enwik8.zip & enwik9.zip"
unzip -o enwik8.zip
rm -f enwik8.zip
unzip -o enwik9.zip
rm -f enwik9.zip

echo "[EXTRACT] linux-7.3.9.tar.xz"
tar -xf linux-7.3.9.tar.xz
rm -f linux-7.3.9.tar.xz

echo "[STREAM] First 16G of enwiki .bz2 -> wiki_slices/wiki_16G.xml (removes .bz2)"
# head -c 16G closes the pipe early once 16 GiB is reached; allow SIGPIPE (141)
set +o pipefail
mkdir -p wiki_slices
bzcat enwiki-latest-pages-articles-multistream.xml.bz2 | head -c 16G > wiki_slices/wiki_16G.xml
rc=$?
set -o pipefail
if [[ "$rc" -ne 0 && "$rc" -ne 141 ]]; then
  echo "[ERROR] Streaming enwiki failed with exit code $rc" >&2
  exit "$rc"
fi
rm -f enwiki-latest-pages-articles-multistream.xml.bz2

SIZES=(1M 2M 4M 8M 16M 32M 64M 128M 256M 512M 1G 2G 4G 6G 8G 10G 12G 14G)

for sz in "${SIZES[@]}"; do
  out_file="wiki_slices/wiki_${sz}.xml"
  echo "[SLICE] $out_file ($sz)"
  head -c "$sz" wiki_slices/wiki_16G.xml > "$out_file"
done

echo "[COMPLETE] All extractions and 16G stream finished in $DEST_DIR"

cd ..
mkdir -p tests
mkdir -p tests/grep-dataset
mv "$DEST_DIR"/* tests/grep-dataset
rm -fr "$DEST_DIR"

rm -f -- "$0"
