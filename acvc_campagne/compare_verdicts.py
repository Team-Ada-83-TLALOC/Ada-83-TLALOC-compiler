#!/usr/bin/env python3
# compare_verdicts.py reference.tsv nouveau.tsv : memes verdicts ? (ACVC A, B, C et Booch ; lot 2)
# --na-admis (lot 8, profil P32) : un test refuse comme non applicable n'est pas un ecart, il est compte a part.
# Seuls les tests presents dans le nouveau fichier sont compares. Code de retour 1 s'il y a un ecart.
import csv, sys

def lit( nom ):
	with open( nom, newline = '', errors = 'replace' ) as h:
		r = list( csv.reader( h, delimiter = '\t', quoting = csv.QUOTE_NONE ) )
	k, v = ( 2 if r[ 0 ][ 0 ] == 'serie' else 1 ), r[ 0 ].index( 'verdict' )			# Booch : serie, programme
	return { tuple( l[ :k ] ): l[ v ] for l in r[ 1: ] if len( l ) > v }

NA	= '--na-admis' in sys.argv
if NA:  sys.argv.remove( '--na-admis' )
ref, nouv = lit( sys.argv[ 1 ] ), lit( sys.argv[ 2 ] )
ecarts = [ ( k, ref.get( k, 'ABSENT' ), nouv[ k ] ) for k in sorted( nouv ) if ref.get( k ) != nouv[ k ] ]
if NA:
	nb = len( ecarts )
	ecarts = [ e for e in ecarts if e[ 2 ] != 'NA_REJET' ]
	print( "%d tests non applicables au profil" % ( nb - len( ecarts ) ) )
for k, a, b in ecarts:  print( "  ECART %-24s %s -> %s" % ( ' '.join( k ), a, b ) )
print( "%d tests compares sur %d, %d ecart(s) de verdict" % ( len( nouv ), len( ref ), len( ecarts ) ) )
sys.exit( 1 if ecarts else 0 )
