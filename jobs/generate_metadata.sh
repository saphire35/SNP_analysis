#!/usr/bin/env bash
set -euo pipefail

export LC_ALL=C
shopt -s nullglob

die() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}

#argument given by user.
#The last command-line argument is the Illumina directory.
if (( $# == 0 )); then
    IFS=$' \t' read -r -a years -p "Years (space-separated): " ||
        die "No years provided."
    IFS= read -r -p "Illumina FASTQ directory: " dir ||
        die "No directory provided."
else
    dir="${@: -1}"
    years=("${@:1:$#-1}")

    if (( $# == 1 )); then
        IFS=$' \t' read -r -a years -p "Years (space-separated): " ||
            die "No years provided."
    fi
fi

(( ${#years[@]} > 0 )) || die "Provide at least one year."
[[ -d "$dir" ]] || die "Directory not found: $dir"

for year in "${years[@]}"; do
    [[ "$year" =~ ^[0-9]{4}$ ]] || die "Invalid year: $year"
done

r1_files=("$dir"/*_1.fastq)
(( ${#r1_files[@]} > 0 )) || die "No R1 FASTQ files found in $dir"

# IHEM example: NG-A4828_IHEM_04380_LY1996_0339_1_libLAO1850
# MUCL example: NG-A8012_MUCL_31316_1997_A_libLAY2143
lib_pattern='^(NG-[^_]+_(IHEM|MUCL)_([0-9]+)_[[:alpha:]]*([0-9]{4})(_[0-9]+)?)_[12AB]_lib[[:alnum:]]+(_lib[[:alnum:]]+)*$'


for year in "${years[@]}"; do
    printf '[INFO] Year %s\n' "$year"

    sample=""
    strain=""
    rows=()
    fc=1

    for path in "${r1_files[@]}"; do
        r1="${path##*/}"
        lib="${r1%_1.fastq}"

        [[ "$lib" =~ $lib_pattern ]] || continue
        [[ "${BASH_REMATCH[4]}" == "$year" ]] || continue

        current_sample="${BASH_REMATCH[1]}"
        current_strain="${BASH_REMATCH[3]}"
        r2="${lib}_2.fastq"

        [[ -f "$dir/$r2" ]] || die "Missing R2 for $r1: $r2"

        if [[ -z "$sample" ]]; then
            sample="$current_sample"
            strain="$current_strain"
        fi

        [[ "$current_sample" == "$sample" ]] ||
            die "Multiple samples match $year: $sample and $current_sample"

        printf '  R1  %s\n  R2  %s\n' "$r1" "$r2"

        printf -v row '%s\t%s\t%s\t%s\tILLUMINA\tFC%03d\t1\tBC%02d\tNA\tRUN%d\tSEQ%d' \
            "$sample" "$lib" "$r1" "$r2" "$fc" "$fc" "$fc" "$fc"
        rows+=("$row")

        ((fc += 1))
    done

    (( ${#rows[@]} > 0 )) ||
        die "No matching Illumina read pairs for $year in $dir"

    out="${strain}_${year}.tsv"
    printf '%s\n' "${rows[@]}" > "$out"
    printf '[INFO] Wrote %s (%d read pairs)\n\n' "$out" "${#rows[@]}"
done
