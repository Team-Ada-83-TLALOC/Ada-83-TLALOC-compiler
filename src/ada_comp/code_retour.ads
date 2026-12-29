------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
		--------------------------------------------------------------------------------
		--	C O D E   D E   R E T O U R   D U   P I L O T E
		--
		--	Ce que TLALOC rend au systeme a la fin de la session :
		--
		--	  0	tous les ordres ont reussi
		--	  1	une exception non rattrapee a arrete le compilateur (rendu par le
		--		run-time, celui de gnat comme celui de TLALOC)
		--	  2	un ordre au moins a ete refuse ou a echoue : erreurs dans un source,
		--		unite non liee, programme non construit, ordre mal ecrit
		--
		--	Ada 83 n'a pas de code de retour. Deux corps pour cette specification :
		--	  pour_gnat/code_retour.adb		T1, le compilateur construit par gnat (make_T1)
		--	  pour_tlaloc/code_retour.adb		TLALOC construit par lui-meme
		---------------------------------------------------------------------------------

					-----------
package					CODE_RETOUR
is					-----------

  procedure SORTIR_EN_ERREUR;										--| FIN IMMEDIATE DU PROGRAMME, CODE 2

	-----------
end	CODE_RETOUR;
	-----------

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
