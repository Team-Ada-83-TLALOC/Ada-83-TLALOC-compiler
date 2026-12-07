-- FCNDECL.ADA -- version TLALOC (lot 72) du paquet de support ACVC que l'implementeur
-- peut modifier : il fournit les zones dont SPPRT13 prend l'adresse (macros
-- VARIABLE_ADDRESS*, ENTRY_ADDRESS* de macros_tlaloc.dfs).

WITH SYSTEM;
PACKAGE FCNDECL IS
	TYPE ZONE_TYPE IS ARRAY ( 1 .. 1024 ) OF LONG_INTEGER;
	ZONE_VARIABLE, ZONE_VARIABLE1, ZONE_VARIABLE2	: ZONE_TYPE;
	ZONE_ENTREE, ZONE_ENTREE1, ZONE_ENTREE2		: ZONE_TYPE;
END FCNDECL;
