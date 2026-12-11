generic
	type T is range <>;
package K_GEN is
	procedure AJOUTER (X : T);
	function SOMME return T;
end K_GEN;
with K_UTIL;
package body K_GEN is
	package CHILDREN is new K_UTIL (T);
	procedure AJOUTER (X : T) is
	begin
		CHILDREN.AJOUTER (X);
	end AJOUTER;
	function SOMME return T is
		S : T := 0;
		procedure CUMULER (X : in T; CONTINUE : out BOOLEAN) is
		begin
			S := S + X;
			CONTINUE := TRUE;
		end CUMULER;
		procedure PARCOURIR is new CHILDREN.ITERATE (CUMULER);
	begin
		PARCOURIR;
		return S;
	end SOMME;
end K_GEN;
