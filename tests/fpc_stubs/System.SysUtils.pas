unit System.SysUtils; {$mode delphiunicode}
{ Стаб для синтаксической проверки во FPC: не является реализацией Delphi RTL }
interface
uses SysUtils;
type Exception = SysUtils.Exception; TEncoding = SysUtils.TEncoding;
function ChangeFileExt(const F, E: string): string;
function GetModuleName(M: PtrUInt): string;
function ForceDirectories(const D: string): Boolean;
function ExtractFileDir(const F: string): string;
function FormatDateTime(const Fmt: string; T: TDateTime): string;
function Now: TDateTime;
implementation
function ForceDirectories(const D: string): Boolean; begin Result := SysUtils.ForceDirectories(D); end;
function ExtractFileDir(const F: string): string; begin Result := SysUtils.ExtractFileDir(F); end;
function FormatDateTime(const Fmt: string; T: TDateTime): string; begin Result := SysUtils.FormatDateTime(Fmt, T); end;
function Now: TDateTime; begin Result := SysUtils.Now; end;
function ChangeFileExt(const F, E: string): string; begin Result := SysUtils.ChangeFileExt(F, E); end;
function GetModuleName(M: PtrUInt): string; begin Result := 'stub'; end;
end.
