with TEXT_IO, graph_undirected_unbounded_controlled;
procedure TGR6 is
	package GR is new graph_undirected_unbounded_controlled (INTEGER, CHARACTER);
	use GR;
	G		: GRAPH;
	A, B, C		: VERTEX;
	L1, L2		: ARC;
	SOMME		: INTEGER := 0;
	ARCS		: NATURAL := 0;
	DE_A		: NATURAL := 0;
	KO		: BOOLEAN := FALSE;
	procedure VERIFIER (COND : BOOLEAN; QUOI : STRING) is
	begin
		if not COND then
			KO := TRUE;
			TEXT_IO.PUT_LINE ("TGR6 ECHEC : " & QUOI);
		end if;
	end VERIFIER;
	procedure SOMMER (THE_VERTEX : in VERTEX; CONTINUE : out BOOLEAN) is
	begin
		SOMME := SOMME + ITEM_OF (THE_VERTEX);
		CONTINUE := TRUE;
	end SOMMER;
	procedure COMPTER (THE_ARC : in ARC; CONTINUE : out BOOLEAN) is
	begin
		ARCS := ARCS + 1;
		CONTINUE := TRUE;
	end COMPTER;
	procedure COMPTER_DE_A (THE_ARC : in ARC; CONTINUE : out BOOLEAN) is
	begin
		DE_A := DE_A + 1;
		CONTINUE := TRUE;
	end COMPTER_DE_A;
	procedure TOUS_LES_SOMMETS is new ITERATE_VERTICES (SOMMER);
	procedure TOUS_LES_ARCS is new ITERATE_ARCS (COMPTER);
	procedure ARCS_D_UN_SOMMET is new REITERATE (COMPTER_DE_A);
begin
	VERIFIER (IS_EMPTY (G), "VIDE AU DEPART");
	ADD (A, 1, G);
	ADD (B, 20, G);
	ADD (C, 300, G);
	CREATE (L1, 'X', A, B, G);
	CREATE (L2, 'Y', A, C, G);
	VERIFIER (NUMBER_OF_VERTICES_IN (G) = 3 and NUMBER_OF_ARCS_IN (G) = 2, "COMPTES");
	VERIFIER (ATTRIBUTE_OF (L1) = 'X' and ATTRIBUTE_OF (L2) = 'Y', "ATTRIBUTS");
	VERIFIER (IS_A_MEMBER (B, G) and IS_A_MEMBER (L2, G), "APPARTENANCE");
	TOUS_LES_SOMMETS (G);
	VERIFIER (SOMME = 321, "ITERATE_VERTICES :" & INTEGER'IMAGE (SOMME));
	TOUS_LES_ARCS (G);
	VERIFIER (ARCS = 2, "ITERATE_ARCS :" & INTEGER'IMAGE (ARCS));
	ARCS_D_UN_SOMMET (A);
	VERIFIER (DE_A = 2, "REITERATE :" & INTEGER'IMAGE (DE_A));
	DESTROY (L1, G);
	VERIFIER (NUMBER_OF_ARCS_IN (G) = 1, "DESTROY");
	REMOVE (B, G);
	VERIFIER (NUMBER_OF_VERTICES_IN (G) = 2, "REMOVE");
	CLEAR (G);
	VERIFIER (IS_EMPTY (G), "CLEAR");
	if KO then
		TEXT_IO.PUT_LINE ("TGR6 KO graph_undirected_unbounded_controlled");
	else
		TEXT_IO.PUT_LINE ("TGR6 OK graph_undirected_unbounded_controlled");
	end if;
end TGR6;
