unit Web.HTTPApp; {$mode delphiunicode}
interface
uses Classes;
type
  TWebRequest = class end;
  TWebResponse = class
  private FContent, FContentType: string; FStatus: Integer; FStream: TStream; FFree: Boolean; FLen: Int64;
  public
    property Content: string read FContent write FContent;
    property ContentType: string read FContentType write FContentType;
    property StatusCode: Integer read FStatus write FStatus;
    property ContentStream: TStream read FStream write FStream;
    property FreeContentStream: Boolean read FFree write FFree;
    property ContentLength: Int64 read FLen write FLen;
  end;
  TWebModule = class(TDataModule) end;
implementation
end.
