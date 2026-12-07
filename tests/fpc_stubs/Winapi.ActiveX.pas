unit Winapi.ActiveX; {$mode delphiunicode}
{ Стаб для синтаксической проверки во FPC: не является реализацией Delphi RTL }
interface
const COINIT_MULTITHREADED = 0;
function CoInitializeEx(pvReserved: Pointer; coInit: Longint): HResult; stdcall;
procedure CoUninitialize; stdcall;
implementation
function CoInitializeEx(pvReserved: Pointer; coInit: Longint): HResult; stdcall; begin Result := S_OK; end;
procedure CoUninitialize; stdcall; begin end;
end.
