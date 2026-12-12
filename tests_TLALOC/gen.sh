# gen <exe source (dans wk/bin)> <etiquette> : runtime rt_<etiq> puis compilateur T<etiq>.exe
gen () {
    SRC=$1; TAG=$2
    ( cd /home/claude/wk/bin; ulimit -s 1048576
      mkdir -p ../PROJECTS/rt_$TAG/ADA__LIB ../PROJECTS/tl_$TAG/ADA__LIB
      sed "s#PROJECTS/rt2#PROJECTS/rt_$TAG#" /tmp/rt2.cmd > /tmp/rt_g_$TAG.cmd
      sed "s#PROJECTS/tl2#PROJECTS/tl_$TAG#; s#PARENT ../runtime#PARENT ../rt_$TAG#" /tmp/mk2.cmd > /tmp/mk_g_$TAG.cmd
      ./$SRC < /tmp/rt_g_$TAG.cmd > /tmp/rt_g_$TAG.log 2>&1
      ./$SRC < /tmp/mk_g_$TAG.cmd > /tmp/mk_g_$TAG.log 2>&1
      grep -c 'TROU\|EXCEPTION\|NOT MADE' /tmp/rt_g_$TAG.log /tmp/mk_g_$TAG.log
      cp ../PROJECTS/tl_$TAG/ADA__LIB/TLALOC.x86exe T$TAG.exe && chmod +x T$TAG.exe && ls -la T$TAG.exe )
}
