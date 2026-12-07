unit Data.Win.ADODB; {$mode delphiunicode}
interface
uses Classes, Data.DB;
type
  TADOConnection = class(TComponent)
  public ConnectionString: string; LoginPrompt, Connected: Boolean; end;
  TADOQuery = class(TComponent)
  private FSQL: TStringList;
  public Connection: TADOConnection; Eof: Boolean;
    constructor Create(AOwner: TComponent); override;
    procedure Open; procedure Next; function FieldByName(const N: string): TField;
    property SQL: TStringList read FSQL; end;
implementation
constructor TADOQuery.Create(AOwner: TComponent); begin inherited; FSQL := TStringList.Create; end;
procedure TADOQuery.Open; begin end; procedure TADOQuery.Next; begin Eof := True; end;
function TADOQuery.FieldByName(const N: string): TField; begin Result := nil; end;
end.
