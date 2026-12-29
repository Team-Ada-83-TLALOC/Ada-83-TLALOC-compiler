#!/usr/bin/python3
# b_campagne.py : campagne ACVC 1.11, serie B (programmes illegaux), pour TLALOC -- lot 94 ;
# lot 95 : un plantage de l'expanseur (un .FINC ecrit) est un B_MANQUE ; critere : compare_b.py.
#
# Un test B ne s'execute pas : chaque ligne marquee "-- ERROR:" doit etre rejetee, aucune
# ligne marquee "-- OK" ne doit l'etre.  Le harnais compile les fichiers du test dans l'ordre
# (base et executable d'une campagne C deja preparee : --campagne), releve les lignes que
# TLALOC signale ("NN:" puis "^ col"), et les confronte aux marques.
#
#   b_campagne.py --campagne camp_X lance [--motif RE] [--jobs N]
#   b_campagne.py --campagne camp_X rapport
#
# Verdicts :
#   B_PASSED        toutes les ERROR signalees, aucune OK, rien d'autre
#   B_PASSED_PLUS   idem, avec des erreurs en plus sur des lignes non marquees (cascades)
#   B_MANQUE        au moins une ERROR non signalee : construction illegale ACCEPTEE
#   B_REFUS_OK      toutes les ERROR signalees, mais une ligne OK rejetee
#   COMPIL_PLANTE, TROU, COMPIL_DELAI : le compilateur n'est pas alle au bout
# Une ERROR est couverte par une erreur signalee de L-3 a L+1, sans marque entre les deux.
import argparse, collections, csv, multiprocessing, os, re, shutil, sys, time
sys.path.insert( 0, os.path.dirname( os.path.abspath( __file__ ) ) )
import campagne_acvc as K

RE_B_FICHIER	= re.compile( r'^(b[0-9a-e](?:\d{4}|[0-9a-z]\d{3}|\d[a-z]\d{2})[a-z])(\d|[a-z])?(m)?\.(ada|dep|tst)$' )
	# lot 104 : section a lettre (b2a003a, b54a01a) : 154 tests B n'etaient pas inventories
RE_MARQUE_ERR	= re.compile( r'--\s*ERROR\b', re.I )
RE_MARQUE_OK	= re.compile( r'--\s*OK\b', re.I )
RE_LIGNE	= re.compile( r'^(\d+):' )

def inventaire( acvc, motif ):
	retires = set()
	for l in open( os.path.join( acvc, "wdrwn83.txt" ), errors = 'replace' ):
		m = K.RE_RETIRE.match( l.strip() )
		if m:  retires.add( m.group( 1 ).lower() )
	tests = collections.OrderedDict()
	for ch in sorted( os.listdir( os.path.join( acvc, "btests" ) ) ):
		rep = os.path.join( acvc, "btests", ch )
		for f in sorted( os.listdir( rep ) ):
			m = RE_B_FICHIER.match( f )
			if not m:  continue
			t = tests.setdefault( m.group( 1 ), { 'nom': m.group( 1 ), 'chap': ch, 'fichiers': [] } )
			g2 = m.group( 2 ) or '0'
			rang = int( g2 ) if g2.isdigit() else 10 + ord( g2 ) - ord( 'a' )
			t[ 'fichiers' ].append( ( rang, bool( m.group( 3 ) ), os.path.join( rep, f ) ) )
	res = []
	for nom, t in tests.items():
		if motif and not re.search( motif, nom ):  continue
		t[ 'fichiers' ].sort()
		textes = [ open( p, errors = 'replace' ).read() for _, _, p in t[ 'fichiers' ] ]
		t[ 'statut' ] = None
		if nom in retires:
			t[ 'statut' ] = 'RETIRE'
		elif any( p.endswith( '.tst' ) and K.macros_manquantes( x ) for ( _, _, p ), x in zip( t[ 'fichiers' ], textes ) ):
			t[ 'statut' ] = 'NON_SUBSTITUE'
		t[ 'tasking' ] = any( K.RE_TASKING.search( K.code_sans_commentaires( x ) ) for x in textes )
		res.append( t )
	return res

RE_OPTIONNELLE = re.compile( r'--.*OPTIONAL', re.I )
OPTIONNELLES = set()								# lot 107 : lignes du dernier fichier lu

def lit_source( p ):
	"""Le texte d'un source tel qu'il est sur le disque : sans newline = '', Python changerait un CR isole en LF."""
	with open( p, errors = 'replace', newline = '' ) as f:  return f.read()

def lignes_source( texte ):
	"""Les lignes d'un source, numerotees comme TLALOC les numerote (29/12) : LF et FF terminent chacun une ligne,
	CR est retire (CR LF = une fin de ligne), VT ne compte pas. Un FF qui suit immediatement un LF est absorbe avec
	lui, comme le fait TEXT_IO (terminateur de ligne puis de page) : LF FF ne fait qu'une ligne. str.splitlines
	coupait aussi sur CR, VT et FF, et decalait les numeros attendus (b25002b, seul test B qui en contient)."""
	l = re.split( '[\n\f]', texte.replace( '\r', '' ).replace( '\n\f', '\n' ) )
	if l and l[ -1 ] == '':  l.pop()
	return l

def marques( texte ):
	err, ok = set(), set()
	OPTIONNELLES.clear()
	for i, l in enumerate( lignes_source( texte ), 1 ):
		if l.strip().startswith( '--' ) and 'OPTIONAL' in l.upper():  continue	# lot 101 : suite de commentaire
		if RE_MARQUE_ERR.search( l ):  err.add( i )				# "ERROR MESSAGE OPTIONAL" (b74001a/b)
		elif RE_MARQUE_OK.search( l ):  ok.add( i )
		elif RE_OPTIONNELLE.search( l ):  OPTIONNELLES.add( i )		# lot 107 : "-- OPTIONAL ERR MESSAGE"
	return err, ok								# sur une ligne de code : erreur permise

def signalees( out ):
	# lignes signalees : "NN:  source" suivie (de pres) d'une ligne "^ col" ; arret : ligne de la
	# premiere ERREUR DE SYNTAXE (l'analyse syntaxique s'arrete la, la suite n'est pas examinee)
	res = collections.OrderedDict()
	courante = None
	arret = None
	for l in out.splitlines():
		m = RE_LIGNE.match( l )
		if m:
			courante = int( m.group( 1 ) )
			continue
		e = K.RE_ERREUR.match( l )
		if e and courante is not None:
			res.setdefault( courante, [] ).append( e.group( 1 ).strip() )
			if arret is None and 'ERREUR DE SYNTAXE' in e.group( 1 ):  arret = courante
	return res, arret

def juge( err, ok, sig ):
	marquees = err | ok
	manques = []
	couvertes = set()
	for L in sorted( err ):
		trouve = None
		for r in sig:
			if r == L:
				trouve = r
			elif L - 3 <= r < L and r not in marquees and not any( x in marquees for x in range( r + 1, L ) ):
				trouve = r
			elif r == L + 1 and r not in marquees:
				trouve = r
			if trouve is not None:  break
		if trouve is None:  manques.append( L )
		else:  couvertes.add( trouve )
	refus_ok = sorted( L for L in ok if L in sig )
	plus = sorted( r for r in sig if r not in couvertes and r not in ok and r not in err and r not in OPTIONNELLES )
	return manques, refus_ok, plus

def site_t1( a, c, t, f, journal ):
	"""Le compilateur de la campagne (TLALOC compile par lui-meme) a plante sur le fichier f sans dire ou. Rejoue
	le test avec T1 (TLALOC bati par gnat, -g, -bargs -E), fichier par fichier jusqu'a f, et rend sa ligne
	"raised EXCEPTION : fichier.adb:ligne ...". Rend '' sans T1 dans la campagne (prepare --t1), ou si T1 ne plante pas."""
	t1_dir = os.path.join( c, "t1_bin" )
	if not os.path.isdir( t1_dir ) or not os.path.isdir( os.path.join( c, "base_t1" ) ):  return ''
	exe = K.exe_de( t1_dir, ( ".exe", ) )
	w = os.path.join( c, "travail_b", t[ 'nom' ] + "_t1" )
	if os.path.exists( w ):  shutil.rmtree( w )
	shutil.copytree( os.path.join( c, "base_t1" ), w )
	leve = ''
	for _, _, p in K.installe_sources( t, w ):
		g = os.path.basename( p )
		rc, out, dd = K.appel( t1_dir, exe, "COMPILE /PROJECT=" + w + "/ " + g, a.delai_compil )
		journal.append( "==== REJEU T1 ====\n$ COMPILE " + g + "\n" + out )
		if g == f:
			leve = ( [ l for l in out.splitlines() if l.startswith( "raised" ) ] or [ "" ] )[ 0 ]
			break
	shutil.rmtree( w, ignore_errors = True )
	return leve

def lance_un( a, t ):
	c = os.path.abspath( a.campagne )
	exe_dir = os.path.join( c, "tlaloc_bin" )
	exe = K.exe_de( exe_dir, ( ".x86exe", ".exe" ) )
	w = os.path.join( c, "travail_b", t[ 'nom' ] )
	if os.path.exists( w ):  shutil.rmtree( w )
	shutil.copytree( os.path.join( c, "base_tlaloc" ), w )
	fichiers = K.installe_sources( t, w )
	journal = []
	t0 = time.time()
	manques, refus, plus, masquees = [], [], [], []
	verdict, detail = None, ''
	nb_sig = 0
	for _, _, p in fichiers:
		f = os.path.basename( p )
		texte = lit_source( p )
		lignes = lignes_source( texte )
		err, ok = marques( texte )
		lib = os.path.join( w, "ADA__LIB" )
		avant = { x: os.path.getmtime( os.path.join( lib, x ) ) for x in os.listdir( lib ) if x.endswith( ".FINC" ) }
		rc, out, dd = K.appel( exe_dir, exe, "COMPILE /PROJECT=" + w + "/ " + f, a.delai_compil )
		expanseur = any( x.endswith( ".FINC" ) and avant.get( x ) != os.path.getmtime( os.path.join( lib, x ) ) for x in os.listdir( lib ) )
			# lot 95 : l'expanseur ne tourne que sans erreur du frontal (XD_ERR_COUNT = 0) ; s'il a ecrit
			# un .FINC, le frontal a tout accepte -- et les erreurs ne s'impriment qu'apres (ERR_PHASE)
		journal.append( "$ COMPILE " + f + "\n" + out )
		if dd:
			verdict, detail = 'COMPIL_DELAI', f
			break
		trous = [ m.group( 1 ) for m in map( K.RE_TROU.match, out.splitlines() ) if m ]
		sig, arret = signalees( out )
		nb_sig += len( sig )
		if ( rc != 0 and rc is not None ) or "unhandled exception" in out or K.RE_EXC.search( out ):
			leve = ( [ l for l in out.splitlines() if l.startswith( "raised" ) ] or [ "" ] )[ 0 ]
			if not leve:  leve = site_t1( a, c, t, f, journal )			# 29/12 : le site du plantage, par T1
			if not sig and ( expanseur or 'expander' in leve or trous ):
				verdict, detail = 'B_MANQUE', "rien de signale, puis plantage de l'expanseur ; " + f + " " + leve[ :100 ]
				manques += [ f + ":" + str( L ) for L in sorted( err ) ]
			else:
				verdict, detail = 'COMPIL_PLANTE', f + " " + leve[ :110 ] + ( " (apres %d ligne(s) signalee(s))" % nb_sig if nb_sig else "" )
			break
		m_, r_, p_ = juge( err, ok, sig )
		if arret is not None:							# analyse syntaxique arretee
			masquees += [ f + ":" + str( L ) for L in m_ if L > arret + 1 ]
			m_ = [ L for L in m_ if L <= arret + 1 ]
			p_ = [ L for L in p_ if L <= arret + 1 ]
		def txt( L ):
			s = lignes[ L - 1 ] if 0 < L <= len( lignes ) else ''
			i = s.find( '--' )
			return f + ":" + str( L ) + " " + ( s[ i: ].strip() if i >= 0 else s.strip() )[ :80 ]
		manques += [ txt( L ) for L in m_ ]
		refus += [ txt( L ) + " <" + "; ".join( sig[ L ] )[ :60 ] + ">" for L in r_ ]
		plus += [ txt( L ) + " <" + "; ".join( sig[ L ] )[ :60 ] + ">" for L in p_ ]
		if trous and not sig and verdict is None:
			verdict, detail = 'B_MANQUE', "rien de signale (TROU de l'expanseur) ; " + trous[ 0 ][ :100 ]
	if verdict is None:
		if manques:	verdict, detail = 'B_MANQUE', "%d manquee(s) ; " % len( manques ) + manques[ 0 ]
		elif refus:	verdict, detail = 'B_REFUS_OK', refus[ 0 ]
		elif masquees:	verdict, detail = 'B_ARRET_SYNTAXE', "%d non examinee(s) apres la premiere erreur de syntaxe" % len( masquees )
		elif plus:	verdict, detail = 'B_PASSED_PLUS', plus[ 0 ]
		else:		verdict, detail = 'B_PASSED', ''
	journal.append( "MANQUES  : " + " | ".join( manques ) )
	journal.append( "REFUS OK : " + " | ".join( refus ) )
	journal.append( "EN PLUS  : " + " | ".join( plus ) )
	journal.append( "MASQUEES : " + " | ".join( masquees ) )
	with open( os.path.join( c, "journaux_b", t[ 'nom' ] + ".log" ), "w" ) as h:
		h.write( "\n".join( journal ) )
	nb_err = sum( len( marques( lit_source( p ) )[ 0 ] ) for _, _, p in fichiers )
	shutil.rmtree( w, ignore_errors = True )
	return verdict, detail.replace( '\t', ' ' ), time.time() - t0, len( manques ), nb_err, len( masquees )

def _travail( arg ):
	a, t = arg
	try:
		return t, lance_un( a, t )
	except Exception as e:
		return t, ( 'HARNAIS', repr( e )[ :150 ], 0.0, 0, 0, 0 )

CHAMPS	= [ 'test', 'chap', 'tasking', 'verdict', 'detail', 'duree', 'manques', 'erreurs', 'masquees' ]

def cmd_lance( a ):
	c = os.path.abspath( a.campagne )
	K.verifie_base( c, a, avec_t1 = True )					# 11/12 : base vide ou perimee -> tout en COMPIL_PLANTE
	os.makedirs( os.path.join( c, "journaux_b" ), exist_ok = True )
	fres = os.path.join( c, "resultats_b.tsv" )
	lignes = {}
	if os.path.exists( fres ):
		for r in csv.DictReader( open( fres ), delimiter = '\t' ):  lignes[ r[ 'test' ] ] = r
	tests = inventaire( a.acvc, a.motif )
	todo = []
	for t in tests:
		if t[ 'statut' ]:
			lignes[ t[ 'nom' ] ] = { 'test': t[ 'nom' ], 'chap': t[ 'chap' ], 'tasking': int( t[ 'tasking' ] ), 'verdict': t[ 'statut' ],
						 'detail': '', 'duree': 0, 'manques': 0, 'erreurs': 0, 'masquees': 0 }
		elif t[ 'nom' ] not in lignes or a.refaire:
			todo.append( t )
	print( "%d tests B inventories, %d a lancer" % ( len( tests ), len( todo ) ), flush = True )
	n = 0
	with multiprocessing.Pool( a.jobs ) as pool:
		for t, ( v, d, du, nm, ne, nq ) in pool.imap_unordered( _travail, [ ( a, t ) for t in todo ] ):
			lignes[ t[ 'nom' ] ] = { 'test': t[ 'nom' ], 'chap': t[ 'chap' ], 'tasking': int( t[ 'tasking' ] ), 'verdict': v,
						 'detail': d, 'duree': "%.1f" % du, 'manques': nm, 'erreurs': ne, 'masquees': nq }
			n += 1
			if n % 25 == 0 or n == len( todo ):
				print( "  %d/%d" % ( n, len( todo ) ), flush = True )
				ecrit( fres, lignes )
	ecrit( fres, lignes )

def ecrit( fres, lignes ):
	with open( fres + ".tmp", "w", newline = '' ) as h:
		w = csv.DictWriter( h, CHAMPS, delimiter = '\t' )
		w.writeheader()
		for k in sorted( lignes ):  w.writerow( lignes[ k ] )
	os.replace( fres + ".tmp", fres )

ORDRE_B	= [ 'B_PASSED', 'B_PASSED_PLUS', 'B_ARRET_SYNTAXE', 'B_REFUS_OK', 'B_MANQUE', 'TROU', 'COMPIL_PLANTE', 'COMPIL_DELAI', 'HARNAIS' ]
NON_LANCES_B	= [ 'RETIRE', 'NON_SUBSTITUE' ]

def cmd_rapport( a ):
	c = os.path.abspath( a.campagne )
	R = list( csv.DictReader( open( os.path.join( c, "resultats_b.tsv" ) ), delimiter = '\t' ) )
	lances = [ r for r in R if r[ 'verdict' ] not in NON_LANCES_B ]
	tot = collections.Counter( r[ 'verdict' ] for r in R )
	out = []
	def p( s = '' ):  out.append( s )
	p( "CAMPAGNE ACVC 1.11 -- TESTS B -- TLALOC" )
	p( "=======================================" )
	p()
	p( "Tests inventories : %d    non lances : %s" % ( len( R ), "  ".join( "%s %d" % ( k, tot[ k ] ) for k in NON_LANCES_B ) ) )
	p( "Tests lances      : %d   (dont tasking : %d)" % ( len( lances ), sum( 1 for r in lances if r[ 'tasking' ] == '1' ) ) )
	ok = tot[ 'B_PASSED' ] + tot[ 'B_PASSED_PLUS' ]
	if lances:  p( "B_PASSED(+PLUS)   : %d  (%.1f %% des lances)" % ( ok, 100.0 * ok / len( lances ) ) )
	ne = sum( int( r[ 'erreurs' ] or 0 ) for r in lances )
	nm = sum( int( r[ 'manques' ] or 0 ) for r in lances )
	nq = sum( int( r.get( 'masquees' ) or 0 ) for r in lances )
	if ne:  p( "Lignes ERROR      : %d ; manquees : %d ; non examinees (arret syntaxique) : %d" % ( ne, nm, nq ) )
	p()
	for k in ORDRE_B:
		if tot[ k ]:  p( "  %-16s %5d" % ( k, tot[ k ] ) )
	p(); p( "PAR CHAPITRE" ); p( "------------" )
	cols = [ k for k in ORDRE_B if tot[ k ] ]
	p( "%-8s %5s  " % ( "", "lanc" ) + " ".join( "%9s" % k.replace( 'B_', '' )[ :9 ] for k in cols ) + "  ERR  MANQ" )
	g = collections.defaultdict( list )
	for r in lances:  g[ r[ 'chap' ] ].append( r )
	for ch in sorted( g ):
		cc = collections.Counter( r[ 'verdict' ] for r in g[ ch ] )
		p( "%-8s %5d  " % ( ch, len( g[ ch ] ) ) + " ".join( "%9s" % ( cc[ k ] or '.' ) for k in cols )
		   + " %4d %5d" % ( sum( int( r[ 'erreurs' ] or 0 ) for r in g[ ch ] ), sum( int( r[ 'manques' ] or 0 ) for r in g[ ch ] ) ) )
	for v in ( 'COMPIL_PLANTE', 'TROU', 'B_REFUS_OK', 'B_MANQUE', 'B_ARRET_SYNTAXE' ):
		sel = [ r for r in lances if r[ 'verdict' ] == v ]
		if not sel:  continue
		p(); p( "%s : %d tests" % ( v, len( sel ) ) ); p( "-" * 40 )
		for r in sel[ :a.top ]:
			p( "  %-9s %s" % ( r[ 'test' ], r[ 'detail' ][ :130 ] ) )
	texte = "\n".join( out ) + "\n"
	open( os.path.join( c, "RAPPORT_B.txt" ), "w" ).write( texte )
	print( texte )

def main():
	ap = argparse.ArgumentParser( description = "Campagne ACVC 1.11, serie B, pour TLALOC" )
	ap.add_argument( "--campagne", required = True, help = "campagne C deja preparee (tlaloc_bin, base_tlaloc)" )
	ap.add_argument( "--acvc", default = os.path.join( K.DEPOT, "acvc83_11" ) )
	sp = ap.add_subparsers( dest = "cmd", required = True )
	p = sp.add_parser( "lance" )
	p.add_argument( "--motif", default = None )
	p.add_argument( "--jobs", type = int, default = os.cpu_count() or 1 )
	p.add_argument( "--delai-compil", type = int, default = 60 )
	p.add_argument( "--refaire", action = "store_true" )
	p.add_argument( "--base-perimee-ok", action = "store_true", help = "lancer meme si l'executable est plus recent que la base" )
	p = sp.add_parser( "rapport" )
	p.add_argument( "--top", type = int, default = 400 )
	a = ap.parse_args()
	{ "lance": cmd_lance, "rapport": cmd_rapport }[ a.cmd ]( a )

if __name__ == "__main__":
	main()
