library SchoolSkillsWeb;

{ Кейс-задача № 4. Веб-приложение SchoolSkills.pro:
  ISAPI-расширение (WebBroker) для Microsoft IIS, Delphi 10.2 Tokyo. }

uses
  Winapi.ActiveX,
  System.Win.ComObj,
  Web.WebBroker,
  Web.Win.ISAPIApp,
  Web.Win.ISAPIThreadPool,
  WebModuleUnit in 'WebModuleUnit.pas' {WebModule1: TWebModule},
  CourseView in 'CourseView.pas';

{$R *.res}

exports
  GetExtensionVersion,
  HttpExtensionProc,
  TerminateExtension;

begin
  CoInitFlags := COINIT_MULTITHREADED;
  Application.Initialize;
  Application.WebModuleClass := WebModuleClass;
  Application.Run;
end.
