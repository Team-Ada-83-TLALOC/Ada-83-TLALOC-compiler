generic
	type T is range <>;
package G3 is
	function PLUS_UN (X : T) return T;
end G3;
package body G3 is
	COMPTE : INTEGER := 0;
	function PLUS_UN (X : T) return T is
	begin
		COMPTE := COMPTE + 1;
		return X + 1;
	end PLUS_UN;
end G3;
generic
	type T is range <>;
function G3F (X : T) return T;
function G3F (X : T) return T is
begin
	return X * 2;
end G3F;
