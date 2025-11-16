#!/bin/bash
#$ -cwd
source ~/virtualenv/bin/activate
#$ -pe onenode 8
#$ -l m_mem_free=5G


python3 eoxoptionprice.py > eoxoutput.txt