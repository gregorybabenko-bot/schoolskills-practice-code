unit System.IOUtils; {$mode delphiunicode}
{ Стаб для синтаксической проверки во FPC: не является реализацией Delphi RTL }
interface
uses SysUtils;
type
  TFile = class
    class procedure AppendAllText(const Path, Contents: string; Encoding: TEncoding);
  end;
implementation
class procedure TFile.AppendAllText(const Path, Contents: string; Encoding: TEncoding);
begin
end;
end.
