------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
		--| CORPS POUR TLALOC : SERVICE SYS_EXIT DE LA LLIR, LE MEME SUR TOUTES LES CIBLES

with MACHINE_CODE;
use  MACHINE_CODE;

					-----------
package body				CODE_RETOUR
is					-----------

			----------------
  procedure		SORTIR_EN_ERREUR
  is			----------------
  begin
    ASM_OP_1'( OPCODE=> SYS_EXIT, VAL=> 2 );

  end	SORTIR_EN_ERREUR;
	----------------

	-----------
end	CODE_RETOUR;
	-----------

--	1	2	3	4	5	6	7	8	9	0	1	2
------------------------------------------------------------------------------------------------------------------------
