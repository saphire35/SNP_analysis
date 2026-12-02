#!/bin/bash
snp_pwd=$PWD
snp_readlink=$(readlink -f .)

for file in nextflow.config main.nf modules/*.nf modules/scripts/*; do
  if [[ -f "$file" ]]; then
    echo "Updating $file path ..."
    sed -i "s|snp_pwd|$snp_pwd|g" "$file"
    sed -i "s|snp_readlink|$snp_readlink|g" "$file"
  else
    echo "No file found at $file"
  fi
done

echo "Update completed."
