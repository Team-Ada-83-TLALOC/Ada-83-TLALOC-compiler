#!/bin/bash
# Lot 7 : CODE /DEBUG. A lancer apres compile_tout.sh. Verifie, pour chaque cible que l'on sait executer, que
# l'exception non rattrapee de tests_TLALOC/site1.ada est annoncee avec son fichier et sa ligne, et que
# addr2line retrouve une ligne par les sections DWARF. Lot 7 bis : si gdb est la (gdb-multiarch pour ARM64 et RISCV64),
# il doit montrer les objets de tests_TLALOC/objets1.ada.
#	./verifie_debug.sh

[ -n "$BASH_VERSION" ] || exec bash "$0" "$@"
set -eE
trap 'echo ; echo "ECHEC : $BASH_COMMAND"' ERR

cd "$(dirname "$0")/bin"
ulimit -s 1048576
PROJET=$(mktemp -d)
mkdir $PROJET/ADA__LIB
SOURCE=$(cd ../tests_TLALOC ; pwd)/site1.ada
RUNTIME=$(cd ../PROJECTS/runtime ; pwd)
ATTENDU="EXCEPTION NON RATTRAPEE : CONSTRAINT_ERROR (site1.ada:32)"

essai () {											# options, executable, emulateur
  echo "=== MAKE $1"
  ./TLALOC.x86exe > $PROJET/journal << FIN
PROJECT $PROJET
PARENT $RUNTIME
LOAD $SOURCE
MAKE $1 SITE1
FIN
  chmod u+x $PROJET/ADA__LIB/$2
  $3 $PROJET/ADA__LIB/$2 > $PROJET/sortie || true
  tail -1 $PROJET/sortie
  [ "$(tail -1 $PROJET/sortie)" = "$ATTENDU" ]
  if command -v addr2line readelf > /dev/null ; then
    ADR=$(readelf -sW $PROJET/ADA__LIB/$2 | awk '/site1__zero/ { print $2 ; exit }')
    LIEU=$(addr2line -e $PROJET/ADA__LIB/$2 $ADR)
    echo "site1.zero : $LIEU"
    [ "$LIEU" = "$SOURCE:14" ]
  fi
}

cat > $PROJET/commandes << 'FIN'
set pagination off
set confirm off
break objets1.ada:81
DEPART
info args
info locals
print l.all
print s.all
print w'first
print m(2, bleu)
print c = vert
print compte
set var t.k := 100
print t.k
up
info locals
break objets1.ada:54
continue
up
up
info args
info locals
FIN

cat > $PROJET/attendu << 'FIN'
entier = 6
v = (3 => 30, 40)
t = (n => 4, s => "wxyz", k => 9)
interieur = true
autre = 5
j = 3
c = vert
car = 120 'x'
x = 2.5
p = 1.75
w = (-1 => 4, 4, 5)
m = ((1, 2, 3), (4, 5, 6))
f1 = (c => bleu, i => 12)
f2 = (c => vert, f => 0.5)
b = (a => 6, b => true)
(val => 5, nom => "abc", suiv => 0x0)
"hello"
-1
6
true
7
100
e = 1
t = (n => 4, s => "wxyz", k => 100)
n = 3
m = 30
r = 1
FIN

objets () {										# options, executable, emulateur
  GDB=gdb
  DEPART=run
  if [ -n "$3" ] ; then GDB=gdb-multiarch ; DEPART=continue ; fi
  if ! command -v $GDB > /dev/null ; then echo "($GDB absent : objets non verifies)" ; return ; fi
  echo "=== MAKE $1, objets vus par $GDB"
  ./TLALOC.x86exe > $PROJET/journal << FIN
PROJECT $PROJET
PARENT $RUNTIME
LOAD $(dirname $SOURCE)/objets1.ada
MAKE $1 OBJETS1
FIN
  chmod u+x $PROJET/ADA__LIB/$2
  sed "s/DEPART/$DEPART/" $PROJET/commandes > $PROJET/commandes.gdb
  if [ -n "$3" ] ; then
    $3 -g 12345 $PROJET/ADA__LIB/$2 > /dev/null &
    sleep 1
    timeout 60 $GDB -batch -ex "target remote :12345" -x $PROJET/commandes.gdb -ex kill $PROJET/ADA__LIB/$2 > $PROJET/vu 2>&1 || true
    wait || true
  else
    timeout 60 $GDB -batch -x $PROJET/commandes.gdb -ex kill $PROJET/ADA__LIB/$2 > $PROJET/vu 2>&1 || true
  fi
  sed -n 's/^\$[0-9]* = //p ; /^[a-z0-9]* = /p' $PROJET/vu | grep -v '^[ls] = ' > $PROJET/retenu		# l et s : des adresses
  diff $PROJET/attendu $PROJET/retenu
  echo "$(wc -l < $PROJET/attendu) valeurs justes"
}

essai "/DEBUG" SITE1.x86exe
essai "/DEBUG /OPTIMIZE" SITE1.x86exe
if command -v qemu-aarch64 > /dev/null ; then essai "/DEBUG /TARGET_CPU=ARM64"   SITE1.arm64exe   qemu-aarch64 ; fi
if command -v qemu-riscv64 > /dev/null ; then essai "/DEBUG /TARGET_CPU=RISCV64" SITE1.riscv64exe qemu-riscv64 ; fi
objets "/DEBUG" OBJETS1.x86exe
objets "/DEBUG /OPTIMIZE" OBJETS1.x86exe
if command -v qemu-aarch64 > /dev/null ; then objets "/DEBUG /TARGET_CPU=ARM64"   OBJETS1.arm64exe   qemu-aarch64 ; fi
if command -v qemu-riscv64 > /dev/null ; then objets "/DEBUG /TARGET_CPU=RISCV64" OBJETS1.riscv64exe qemu-riscv64 ; fi
rm -rf $PROJET

echo
echo "DEBUG : TOUT EST COMME ATTENDU"
