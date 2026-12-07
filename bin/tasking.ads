------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with SYSTEM;
			-------
	package		TASKING
			-------
is
			-- Etape 1 : les points d'execution. Une tache aura un point d'execution : ses piles et
			-- son contexte machine (bloc de LLIR_hardware_support V8, services CTX_SAVE et
			-- CTX_RESTORE). Le programme principal a le sien, cree a l'elaboration du paquetage.
			-- Rien ici ne depend de la machine : tout passe par la LLIR.

  TAILLE_PAR_DEFAUT		:constant	:= 131_072;						-- octets : piles et co-pile d'un point

  type POINT		is private;

  function  POINT_COURANT						return POINT;

  function  CREER		( ENTREE	:SYSTEM.ADDRESS;					-- P'ADDRESS d'une procedure sans parametre,
			  TAILLE	:NATURAL	:= TAILLE_PAR_DEFAUT )	return POINT;		-- qui ne doit jamais revenir

  procedure BASCULER	( VERS	:POINT );							-- quitte le point courant, reprend VERS ;
												-- revient quand un autre point bascule vers lui
private

  type DESCRIPTEUR;
  type POINT		is access DESCRIPTEUR;

end	TASKING;
	-------
