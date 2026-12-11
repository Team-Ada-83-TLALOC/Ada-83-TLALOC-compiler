generic
	type ITEM is private;
package A3_GEN is
	function PLUS_PETIT (A, B : NATURAL) return NATURAL;
end A3_GEN;
with A3_UTIL;
package body A3_GEN is
	package NATURAL_UTILITIES is new A3_UTIL (NUMBER => NATURAL);
	function PLUS_PETIT (A, B : NATURAL) return NATURAL is
	begin
		return NATURAL_UTILITIES.MIN (A, B);
	end PLUS_PETIT;
end A3_GEN;
