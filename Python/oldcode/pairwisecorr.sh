#!/bin/bash
#$ -cwd
source ~/virtualenv/bin/activate
#$ -pe onenode 2
#$ -l m_mem_free=10G
python3 pairwisecorr3.py > output.txt
