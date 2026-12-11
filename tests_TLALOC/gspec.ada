with G3;
generic
	type T is range <>;
package GSPEC is
	package SPEC3 is new G3 (T);					-- INSTANCE DANS LA SPECIFICATION
end GSPEC;
