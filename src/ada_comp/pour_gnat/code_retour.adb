------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
		--| CORPS POUR T1, CONSTRUIT PAR GNAT : LA FONCTION exit DE LA BIBLIOTHEQUE C, QUI VIDE
		--| D'ABORD LES TAMPONS DE LA SORTIE STANDARD

					-----------
package body				CODE_RETOUR
is					-----------

  procedure EXIT_C			( CODE :INTEGER );
  pragma INTERFACE			( C, EXIT_C );
  pragma INTERFACE_NAME		( EXIT_C, "exit" );								--| PRAGMA PROPRE A GNAT


			----------------
  procedure		SORTIR_EN_ERREUR
  is			----------------
  begin
    EXIT_C( 2 );

  end	SORTIR_EN_ERREUR;
	----------------

	-----------
end	CODE_RETOUR;
	-----------

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
