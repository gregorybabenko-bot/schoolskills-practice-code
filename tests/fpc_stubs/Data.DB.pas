unit Data.DB; {$mode delphiunicode}
interface
type TField = class
  function AsString: string; function AsInteger: Integer; end;
implementation
function TField.AsString: string; begin Result := ''; end;
function TField.AsInteger: Integer; begin Result := 0; end;
end.
