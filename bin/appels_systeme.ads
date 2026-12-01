with SYSTEM;
					--------------
	package			APPELS_SYSTEME
is					--------------
--|
--|	Lot 69 (temps 2 des generiques) : appels systeme des fichiers de SEQUENTIAL_IO et
--|	DIRECT_IO.  Leurs corps generiques sont copies a chaque instance et compiles comme du
--|	code ordinaire, a la profondeur de l'instance : le code machine, qui designe son cadre
--|	par un niveau statique fige, ne peut pas y rester.  Il est ici, dans des fonctions de
--|	bibliotheque (niveau 1), comme les appels de TEXT_IO dans son propre corps.
--|	Chaque fonction rend le resultat de l'appel systeme : descripteur ou nombre d'octets,
--|	negatif en cas d'echec.
--|

  function  CREER		( NOM :STRING )						return INTEGER;
  function  OUVRIR		( NOM :STRING )						return INTEGER;
  function  FERMER		( ID :INTEGER )						return INTEGER;
  function  DETRUIRE		( NOM :STRING )						return INTEGER;

  function  POSITIONNER	( ID :INTEGER; POSITION :INTEGER )				return INTEGER;	-- octets depuis le debut
  function  POSITION		( ID :INTEGER )						return INTEGER;
  function  TAILLE		( ID :INTEGER )						return INTEGER;

  function  LIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER;
  function  ECRIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER;

  function  NOM_TEMPORAIRE								return STRING;	-- lot 71 : nom d'un fichier
											-- temporaire (LRM 14.2.1) inexistant

		-- Lot 71 : un flottant simple (FLOAT, DIGITS 6 au plus) est calcule et range en double,
		-- mais occupe 4 octets (IEEE simple) dans un fichier de SEQUENTIAL_IO ou de DIRECT_IO.
  function  LIRE_DOUBLE	( ADR :SYSTEM.ADDRESS )					return LONG_FLOAT;
  procedure ECRIRE_DOUBLE	( ADR :SYSTEM.ADDRESS; V :LONG_FLOAT );
  function  EN_SIMPLE		( V :LONG_FLOAT )						return INTEGER;	-- motif IEEE simple
  function  DE_SIMPLE		( MOTIF :INTEGER )						return LONG_FLOAT;

	--------------
end	APPELS_SYSTEME;
	--------------
