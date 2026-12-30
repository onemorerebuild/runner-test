#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

# Every file on disk that no package claims.
cat /var/lib/dpkg/info/*.list | sed -E 's#^/(bin|sbin|lib|lib64)/#/usr/\1/#' | sort -u > owned.txt
{ sudo find / -xdev ! -type d -printf '%p\t%s\n' 2> /dev/null || true; } | sort -t $'\t' -k1,1 > disk.txt
join -t $'\t' -v 1 disk.txt owned.txt > leftover.txt

{
  echo "### Files without a package: $(wc -l < leftover.txt)"
  echo '```'
  awk -F'\t' '{
    n = split($1, p, "/"); dir = ""
    for (i = 2; i < n && i <= 4; i++) dir = dir "/" p[i]
    if (dir == "") dir = "/"
    size[dir] += $2; count[dir]++
  } END { for (d in size) printf "%8.1f MB %7d files  %s\n", size[d] / 1e6, count[d], d }' leftover.txt | sort -rn
  echo '```'
} >> "$GITHUB_STEP_SUMMARY"

echo "::group::Full list"
cut -f1 leftover.txt
echo "::endgroup::"
