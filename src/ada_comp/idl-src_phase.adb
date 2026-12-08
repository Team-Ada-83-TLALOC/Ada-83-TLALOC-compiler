------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( IDL )

				---------
	procedure			SRC_PHASE
				---------
is
		--| LOT 114 : RELEVE DES UNITES D'UN SOURCE, APRES L'ANALYSE SYNTAXIQUE SEULE.
		--| POUR CHAQUE UNITE DE LA COMPILATION : CE QU'ELLE EST (SPECIFICATION, CORPS,
		--| SOUS-UNITE) ET SON NOM, LES UNITES NOMMEES PAR SES CLAUSES WITH, LES
		--| SOUS-UNITES QU'ANNONCENT SES SOUCHES. LE RELEVE VA AU CATALOGUE, SOUS LE
		--| SOURCE DONNE A CATALOGUE.NOTER_SOURCE : C'EST CE QUE LIT MAKE POUR ORDONNER
		--| LES COMPILATIONS. RIEN N'EST RELEVE D'UN SOURCE QUI A DES ERREURS DE SYNTAXE.

			-----------
  function		NOM_COMPLET	( NOM :TREE )		return STRING
  is			-----------
  begin
    if  NOM.TY = DN_SELECTED  then										--| SEPARATE( A.B.C )
      return NOM_COMPLET( D( AS_NAME, NOM ) ) & '.' & NOM_COMPLET( D( AS_DESIGNATOR, NOM ) );
    elsif  A_ATTRIBUT( LX_SYMREP, NOM )  then
      return PRINT_NAME( D( LX_SYMREP, NOM ) );
    end if;
    return "?";

  end	NOM_COMPLET;
	-----------


			---------------
  procedure		RELEVER_LES_WITH	( COMP_UNIT :TREE )
  is			---------------
    CONTEXTE		: SEQ_TYPE	:= LIST( D( AS_CONTEXT_ELEM_S, COMP_UNIT ) );
    ELEMENT		: TREE;
    NOMS			: SEQ_TYPE;
    NOM			: TREE;
  begin
    while  not IS_EMPTY( CONTEXTE )  loop
      POP( CONTEXTE, ELEMENT );
      if  ELEMENT.TY = DN_WITH  then
        NOMS := LIST( D( AS_NAME_S, ELEMENT ) );
        while  not IS_EMPTY( NOMS )  loop
	POP( NOMS, NOM );
	if  A_ATTRIBUT( LX_SYMREP, NOM )  then							--| UN NOM DEVELOPPE EST UNE ERREUR, DITE PAR LIB_PHASE
	  CATALOGUE.SOURCES.NOTER_BESOIN( PRINT_NAME( D( LX_SYMREP, NOM ) ) );
	end if;
        end loop;
      end if;
    end loop;

  end	RELEVER_LES_WITH;
	---------------


			------------------
  procedure		RELEVER_LES_SOUCHES	( CORPS :TREE; NOM_DU_CORPS :STRING )
  is			------------------
    ITEM_SEQ		: SEQ_TYPE;									--| MEME PARCOURS QUE WRITE_LIB.NOTER_LES_SOUCHES (LRM 10.2)
    ITEM			: TREE;
  begin
    if  CORPS.TY /= DN_SUBPROGRAM_BODY  and then  CORPS.TY /= DN_PACKAGE_BODY  and then  CORPS.TY /= DN_TASK_BODY  then
      return;
    elsif  D( AS_BODY, CORPS ).TY /= DN_BLOCK_BODY  then
      return;
    end if;
    ITEM_SEQ := LIST( D( AS_ITEM_S, D( AS_BODY, CORPS ) ) );
    while  not IS_EMPTY( ITEM_SEQ )  loop
      POP( ITEM_SEQ, ITEM );
      if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY  or else  ITEM.TY = DN_TASK_BODY )
	and then  D( AS_BODY, ITEM ).TY = DN_STUB
      then
        CATALOGUE.SOURCES.NOTER_ATTENDUE( NOM_DU_CORPS & '.' & NOM_COMPLET( D( AS_SOURCE_NAME, ITEM ) ) );
      end if;
    end loop;

  end	RELEVER_LES_SOUCHES;
	------------------

begin
  OPEN_IDL_TREE_FILE( IDL.LIB_PATH( 1 .. LIB_PATH_LENGTH ) & "$$$.TMP" );

  if  DI( XD_ERR_COUNT, TREE_ROOT ) = 0  then

    declare
      USER_ROOT		: constant TREE	:= D( XD_USER_ROOT, TREE_ROOT );
      COMPILATION		: constant TREE	:= D( XD_STRUCTURE, USER_ROOT );
      COMP_UNIT_SEQ		: SEQ_TYPE	:= LIST( D( AS_COMPLTN_UNIT_S, COMPILATION ) );
      COMP_UNIT		: TREE;
      UNITE			: TREE;
    begin
      CATALOGUE.SOURCES.COMMENCER_RELEVE;

      while  not IS_EMPTY( COMP_UNIT_SEQ )  loop
        POP( COMP_UNIT_SEQ, COMP_UNIT );
        UNITE := D( AS_ALL_DECL, COMP_UNIT );

        if  UNITE.TY /= DN_VOID  then									--| PAS UNE COMPILATION DE PRAGMAS SEULS
	RELEVER_LES_WITH( COMP_UNIT );
	if  TASKING_VU  then									--| TASKING E2 : LE WITH IMPLICITE DU NOYAU (LIB_PHASE)
	  CATALOGUE.SOURCES.NOTER_BESOIN( "TASKING" );						--| EST UN BESOIN POUR MAKE AUSSI
	end if;

	if  UNITE.TY = DN_SUBUNIT  then
	  declare
	    NOM	: constant STRING	:= NOM_COMPLET( D( AS_NAME, UNITE ) ) & '.'
					   & NOM_COMPLET( D( AS_SOURCE_NAME, D( AS_SUBUNIT_BODY, UNITE ) ) );
	  begin
	    CATALOGUE.SOURCES.NOTER_FOURNIE( 'U', NOM );
	    RELEVER_LES_SOUCHES( D( AS_SUBUNIT_BODY, UNITE ), NOM );
	  end;

	elsif  UNITE.TY = DN_PACKAGE_BODY  or else  UNITE.TY = DN_SUBPROGRAM_BODY  then
	  CATALOGUE.SOURCES.NOTER_FOURNIE( 'C', NOM_COMPLET( D( AS_SOURCE_NAME, UNITE ) ) );
	  RELEVER_LES_SOUCHES( UNITE, NOM_COMPLET( D( AS_SOURCE_NAME, UNITE ) ) );

	else												--| DECLARATION DE PAQUETAGE, DE SOUS-PROGRAMME,
	  CATALOGUE.SOURCES.NOTER_FOURNIE( 'S', NOM_COMPLET( D( AS_SOURCE_NAME, UNITE ) ) );		--| GENERIQUE, INSTANCIATION
	end if;
        end if;
      end loop;
    end;

  end if;

  CLOSE_IDL_TREE_FILE;

end	SRC_PHASE;
	---------

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
