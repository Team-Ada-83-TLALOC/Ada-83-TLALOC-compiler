#!/bin/bash
# booch_b04_gnat.sh <dir programmes> <dir gnat> <suffixe> : construit et execute sous GNAT (-gnat83) chaque Fnnn.ada
# de <dir programmes> ; traces dans <dir gnat>/traces_gnat_<suffixe>/, verdicts dans <dir gnat>/gnat_b04<suffixe>.tsv.
# <dir gnat>/src contient les sources Booch decoupes par gnatchop.
P=$1; G=$2; S=$3; mkdir -p $G/b04$S $G/objb04$S $G/traces_gnat_$S; cd $G/b04$S && cp $P/F*.ada . && gnatchop -q -w F*.ada .
cd $G/objb04$S && : > $G/gnat_b04$S.tsv
for f in $G/b04$S/f*.adb; do n=$(basename $f .adb); N=$(echo $n | tr a-z A-Z); rm -f ./$n
  E=$(gnatmake -q -gnat83 -gnato -gnatE -gnatws -aI$G/src -aI$G/b04$S $n 2>&1 | grep -v warning | head -3 | tr '\n' ' ' | cut -c1-260)
  if [ -x ./$n ]; then timeout 20 ./$n > $G/traces_gnat_$S/$N.txt 2>&1; V="EXEC_rc=$?"; else : > $G/traces_gnat_$S/$N.txt; V=COMPIL_KO; fi
  printf "%s\t%s\t%s\t%s\n" $N "$V" "$(md5sum < $G/traces_gnat_$S/$N.txt | cut -c1-8)" "$E" >> $G/gnat_b04$S.tsv
done
