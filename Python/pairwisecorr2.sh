#!/bin/bash
#$ -cwd
source ~/virtualenv/bin/activate
#$ -pe onenode 8
#$ -l m_mem_free=5G


# Get the months from command-line arguments
months=$1

# Get the output file name from command-line arguments
output_file=$2

python3 pairwisecorr5.py $months $output_file > output2.txt
