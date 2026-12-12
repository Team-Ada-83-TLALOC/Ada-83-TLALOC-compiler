with TEXT_IO, Graph_Directed_Bounded_Managed;
procedure Y25 is
	-- B06 : Graph_Directed_Bounded_Managed
	package I is new Graph_Directed_Bounded_Managed (INTEGER, CHARACTER, 8, 8);
	G, H : I.Graph (3, 2);
	V1, V2, V3, V4, W1, W2, NV : I.Vertex;
	L1, L2, L3, LH, NA : I.Arc;
	X : INTEGER := 0;
	C : CHARACTER := ' ';
	OUI : BOOLEAN := FALSE;

	procedure PREPARER is
	begin
		I.Clear (G); I.Clear (H);
		NV := I.Null_Vertex; NA := I.Null_Arc;
		I.Add (V1, 1, G); I.Add (V2, 2, G); I.Add (V3, 3, G);
		I.Create (L1, 'a', V1, V2, G); I.Create (L2, 'b', V2, V3, G);
		I.Add (W1, 7, H); I.Add (W2, 8, H);
		I.Create (LH, 'h', W1, W2, H);
	end PREPARER;
	procedure ETAT (QUOI : in STRING) is
	begin
		TEXT_IO.PUT_LINE (QUOI & " ; apres : " & "G :" & INTEGER'IMAGE (I.Number_Of_Vertices_In (G)) & " sommets," & INTEGER'IMAGE (I.Number_Of_Arcs_In (G)) & " arcs ; H :"
			 & INTEGER'IMAGE (I.Number_Of_Vertices_In (H)) & " sommets," & INTEGER'IMAGE (I.Number_Of_Arcs_In (H)) & " arcs");
	exception
		when others => TEXT_IO.PUT_LINE (QUOI & " ; apres : ETAT ILLISIBLE");
	end ETAT;
begin
	PREPARER;
	begin
		I.Remove (NV, G);
		ETAT (" 1 I.Remove (NV, G) : aucune exception");
	exception
		when I.Overflow => ETAT (" 1 I.Remove (NV, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT (" 1 I.Remove (NV, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT (" 1 I.Remove (NV, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT (" 1 I.Remove (NV, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT (" 1 I.Remove (NV, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT (" 1 I.Remove (NV, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 1 I.Remove (NV, G) : CONSTRAINT_ERROR");
		when others => ETAT (" 1 I.Remove (NV, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Remove (W1, G);
		ETAT (" 2 I.Remove (W1, G) : aucune exception");
	exception
		when I.Overflow => ETAT (" 2 I.Remove (W1, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT (" 2 I.Remove (W1, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT (" 2 I.Remove (W1, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT (" 2 I.Remove (W1, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT (" 2 I.Remove (W1, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT (" 2 I.Remove (W1, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 2 I.Remove (W1, G) : CONSTRAINT_ERROR");
		when others => ETAT (" 2 I.Remove (W1, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Set_Item (NV, 1);
		ETAT (" 3 I.Set_Item (NV, 1) : aucune exception");
	exception
		when I.Overflow => ETAT (" 3 I.Set_Item (NV, 1) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT (" 3 I.Set_Item (NV, 1) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT (" 3 I.Set_Item (NV, 1) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT (" 3 I.Set_Item (NV, 1) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT (" 3 I.Set_Item (NV, 1) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT (" 3 I.Set_Item (NV, 1) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 3 I.Set_Item (NV, 1) : CONSTRAINT_ERROR");
		when others => ETAT (" 3 I.Set_Item (NV, 1) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		X := I.Item_Of (NV);
		ETAT (" 4 X := I.Item_Of (NV) : aucune exception");
	exception
		when I.Overflow => ETAT (" 4 X := I.Item_Of (NV) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT (" 4 X := I.Item_Of (NV) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT (" 4 X := I.Item_Of (NV) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT (" 4 X := I.Item_Of (NV) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT (" 4 X := I.Item_Of (NV) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT (" 4 X := I.Item_Of (NV) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 4 X := I.Item_Of (NV) : CONSTRAINT_ERROR");
		when others => ETAT (" 4 X := I.Item_Of (NV) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		X := I.Number_Of_Arcs_From (NV);
		ETAT (" 5 X := I.Number_Of_Arcs_From (NV) : aucune exception");
	exception
		when I.Overflow => ETAT (" 5 X := I.Number_Of_Arcs_From (NV) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT (" 5 X := I.Number_Of_Arcs_From (NV) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT (" 5 X := I.Number_Of_Arcs_From (NV) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT (" 5 X := I.Number_Of_Arcs_From (NV) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT (" 5 X := I.Number_Of_Arcs_From (NV) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT (" 5 X := I.Number_Of_Arcs_From (NV) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 5 X := I.Number_Of_Arcs_From (NV) : CONSTRAINT_ERROR");
		when others => ETAT (" 5 X := I.Number_Of_Arcs_From (NV) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Create (L3, 'x', NV, V1, G);
		ETAT (" 6 I.Create (L3, 'x', NV, V1, G) : aucune exception");
	exception
		when I.Overflow => ETAT (" 6 I.Create (L3, 'x', NV, V1, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT (" 6 I.Create (L3, 'x', NV, V1, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT (" 6 I.Create (L3, 'x', NV, V1, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT (" 6 I.Create (L3, 'x', NV, V1, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT (" 6 I.Create (L3, 'x', NV, V1, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT (" 6 I.Create (L3, 'x', NV, V1, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 6 I.Create (L3, 'x', NV, V1, G) : CONSTRAINT_ERROR");
		when others => ETAT (" 6 I.Create (L3, 'x', NV, V1, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Create (L3, 'x', V1, NV, G);
		ETAT (" 7 I.Create (L3, 'x', V1, NV, G) : aucune exception");
	exception
		when I.Overflow => ETAT (" 7 I.Create (L3, 'x', V1, NV, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT (" 7 I.Create (L3, 'x', V1, NV, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT (" 7 I.Create (L3, 'x', V1, NV, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT (" 7 I.Create (L3, 'x', V1, NV, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT (" 7 I.Create (L3, 'x', V1, NV, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT (" 7 I.Create (L3, 'x', V1, NV, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 7 I.Create (L3, 'x', V1, NV, G) : CONSTRAINT_ERROR");
		when others => ETAT (" 7 I.Create (L3, 'x', V1, NV, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Create (L3, 'x', W1, V1, G);
		ETAT (" 8 I.Create (L3, 'x', W1, V1, G) : aucune exception");
	exception
		when I.Overflow => ETAT (" 8 I.Create (L3, 'x', W1, V1, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT (" 8 I.Create (L3, 'x', W1, V1, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT (" 8 I.Create (L3, 'x', W1, V1, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT (" 8 I.Create (L3, 'x', W1, V1, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT (" 8 I.Create (L3, 'x', W1, V1, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT (" 8 I.Create (L3, 'x', W1, V1, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 8 I.Create (L3, 'x', W1, V1, G) : CONSTRAINT_ERROR");
		when others => ETAT (" 8 I.Create (L3, 'x', W1, V1, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Create (L3, 'x', V1, W1, G);
		ETAT (" 9 I.Create (L3, 'x', V1, W1, G) : aucune exception");
	exception
		when I.Overflow => ETAT (" 9 I.Create (L3, 'x', V1, W1, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT (" 9 I.Create (L3, 'x', V1, W1, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT (" 9 I.Create (L3, 'x', V1, W1, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT (" 9 I.Create (L3, 'x', V1, W1, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT (" 9 I.Create (L3, 'x', V1, W1, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT (" 9 I.Create (L3, 'x', V1, W1, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT (" 9 I.Create (L3, 'x', V1, W1, G) : CONSTRAINT_ERROR");
		when others => ETAT (" 9 I.Create (L3, 'x', V1, W1, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Destroy (NA, G);
		ETAT ("10 I.Destroy (NA, G) : aucune exception");
	exception
		when I.Overflow => ETAT ("10 I.Destroy (NA, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("10 I.Destroy (NA, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("10 I.Destroy (NA, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("10 I.Destroy (NA, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("10 I.Destroy (NA, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("10 I.Destroy (NA, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("10 I.Destroy (NA, G) : CONSTRAINT_ERROR");
		when others => ETAT ("10 I.Destroy (NA, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Destroy (LH, G);
		ETAT ("11 I.Destroy (LH, G) : aucune exception");
	exception
		when I.Overflow => ETAT ("11 I.Destroy (LH, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("11 I.Destroy (LH, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("11 I.Destroy (LH, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("11 I.Destroy (LH, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("11 I.Destroy (LH, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("11 I.Destroy (LH, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("11 I.Destroy (LH, G) : CONSTRAINT_ERROR");
		when others => ETAT ("11 I.Destroy (LH, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		C := I.Attribute_Of (NA);
		ETAT ("12 C := I.Attribute_Of (NA) : aucune exception");
	exception
		when I.Overflow => ETAT ("12 C := I.Attribute_Of (NA) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("12 C := I.Attribute_Of (NA) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("12 C := I.Attribute_Of (NA) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("12 C := I.Attribute_Of (NA) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("12 C := I.Attribute_Of (NA) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("12 C := I.Attribute_Of (NA) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("12 C := I.Attribute_Of (NA) : CONSTRAINT_ERROR");
		when others => ETAT ("12 C := I.Attribute_Of (NA) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Set_Attribute (NA, 'z');
		ETAT ("13 I.Set_Attribute (NA, 'z') : aucune exception");
	exception
		when I.Overflow => ETAT ("13 I.Set_Attribute (NA, 'z') : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("13 I.Set_Attribute (NA, 'z') : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("13 I.Set_Attribute (NA, 'z') : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("13 I.Set_Attribute (NA, 'z') : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("13 I.Set_Attribute (NA, 'z') : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("13 I.Set_Attribute (NA, 'z') : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("13 I.Set_Attribute (NA, 'z') : CONSTRAINT_ERROR");
		when others => ETAT ("13 I.Set_Attribute (NA, 'z') : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		OUI := I.Is_A_Member (NV, G);
		ETAT ("14 OUI := I.Is_A_Member (NV, G) : aucune exception");
	exception
		when I.Overflow => ETAT ("14 OUI := I.Is_A_Member (NV, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("14 OUI := I.Is_A_Member (NV, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("14 OUI := I.Is_A_Member (NV, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("14 OUI := I.Is_A_Member (NV, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("14 OUI := I.Is_A_Member (NV, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("14 OUI := I.Is_A_Member (NV, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("14 OUI := I.Is_A_Member (NV, G) : CONSTRAINT_ERROR");
		when others => ETAT ("14 OUI := I.Is_A_Member (NV, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		OUI := I.Is_A_Member (NA, G);
		ETAT ("15 OUI := I.Is_A_Member (NA, G) : aucune exception");
	exception
		when I.Overflow => ETAT ("15 OUI := I.Is_A_Member (NA, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("15 OUI := I.Is_A_Member (NA, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("15 OUI := I.Is_A_Member (NA, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("15 OUI := I.Is_A_Member (NA, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("15 OUI := I.Is_A_Member (NA, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("15 OUI := I.Is_A_Member (NA, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("15 OUI := I.Is_A_Member (NA, G) : CONSTRAINT_ERROR");
		when others => ETAT ("15 OUI := I.Is_A_Member (NA, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Remove (V2, G);
		ETAT ("16 I.Remove (V2, G) : aucune exception");
	exception
		when I.Overflow => ETAT ("16 I.Remove (V2, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("16 I.Remove (V2, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("16 I.Remove (V2, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("16 I.Remove (V2, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("16 I.Remove (V2, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("16 I.Remove (V2, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("16 I.Remove (V2, G) : CONSTRAINT_ERROR");
		when others => ETAT ("16 I.Remove (V2, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		NV := I.Source_Of (NA);
		ETAT ("17 NV := I.Source_Of (NA) : aucune exception");
	exception
		when I.Overflow => ETAT ("17 NV := I.Source_Of (NA) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("17 NV := I.Source_Of (NA) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("17 NV := I.Source_Of (NA) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("17 NV := I.Source_Of (NA) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("17 NV := I.Source_Of (NA) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("17 NV := I.Source_Of (NA) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("17 NV := I.Source_Of (NA) : CONSTRAINT_ERROR");
		when others => ETAT ("17 NV := I.Source_Of (NA) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Add (V4, 4, G);
		ETAT ("18 I.Add (V4, 4, G) : aucune exception");
	exception
		when I.Overflow => ETAT ("18 I.Add (V4, 4, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("18 I.Add (V4, 4, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("18 I.Add (V4, 4, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("18 I.Add (V4, 4, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("18 I.Add (V4, 4, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("18 I.Add (V4, 4, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("18 I.Add (V4, 4, G) : CONSTRAINT_ERROR");
		when others => ETAT ("18 I.Add (V4, 4, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Create (L3, 'c', V3, V1, G);
		ETAT ("19 I.Create (L3, 'c', V3, V1, G) : aucune exception");
	exception
		when I.Overflow => ETAT ("19 I.Create (L3, 'c', V3, V1, G) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("19 I.Create (L3, 'c', V3, V1, G) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("19 I.Create (L3, 'c', V3, V1, G) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("19 I.Create (L3, 'c', V3, V1, G) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("19 I.Create (L3, 'c', V3, V1, G) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("19 I.Create (L3, 'c', V3, V1, G) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("19 I.Create (L3, 'c', V3, V1, G) : CONSTRAINT_ERROR");
		when others => ETAT ("19 I.Create (L3, 'c', V3, V1, G) : AUTRE EXCEPTION");
	end;
	PREPARER;
	begin
		I.Copy (H, G); I.Copy (G, H);
		ETAT ("20 I.Copy (H, G); I.Copy (G, H) : aucune exception");
	exception
		when I.Overflow => ETAT ("20 I.Copy (H, G); I.Copy (G, H) : OVERFLOW");
		when I.Vertex_Is_Null => ETAT ("20 I.Copy (H, G); I.Copy (G, H) : VERTEX_IS_NULL");
		when I.Vertex_Is_Not_In_Graph => ETAT ("20 I.Copy (H, G); I.Copy (G, H) : VERTEX_IS_NOT_IN_GRAPH");
		when I.Vertex_Has_References => ETAT ("20 I.Copy (H, G); I.Copy (G, H) : VERTEX_HAS_REFERENCES");
		when I.Arc_Is_Null => ETAT ("20 I.Copy (H, G); I.Copy (G, H) : ARC_IS_NULL");
		when I.Arc_Is_Not_In_Graph => ETAT ("20 I.Copy (H, G); I.Copy (G, H) : ARC_IS_NOT_IN_GRAPH");
		when CONSTRAINT_ERROR | NUMERIC_ERROR => ETAT ("20 I.Copy (H, G); I.Copy (G, H) : CONSTRAINT_ERROR");
		when others => ETAT ("20 I.Copy (H, G); I.Copy (G, H) : AUTRE EXCEPTION");
	end;
	TEXT_IO.PUT_LINE ("Y25 FIN");
end Y25;
