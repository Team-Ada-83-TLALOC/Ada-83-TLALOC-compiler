# temoin <camp> <dir> <MAIN> <source.ada> : construit un temoin REPORT ; l'executable est <dir>/ADA__LIB/<MAIN>.x86exe
temoin () {
    C=$1; W=$2; M=$3; S=$4; SUP=/home/claude/team-ada-83-tlaloc/ada-83-tlaloc-compiler/acvc83_11/support
    rm -rf $W; mkdir -p $W/ADA__LIB
    ( cd $C/tlaloc_bin; ulimit -s 1048576
      printf "PROJECT $W\nPARENT $C/rt\nLOAD $SUP/report.ads\nLOAD $SUP/report.adb\nLOAD $S\nMAKE $M\n" | ./TLALOC.x86exe > $W/log 2>&1 )
    chmod +x $W/ADA__LIB/$M.x86exe 2>/dev/null || tail -5 $W/log
}
