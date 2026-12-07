unit WebModuleUnit;

{ Обработчик запроса: читает список курсов из MS SQL Server через ADO (dbGo)
  и возвращает HTML-страницу. ADO входит во все редакции Delphi 10.2,
  включая Professional и Community. }

interface

uses
  System.SysUtils, System.Classes, System.IniFiles, System.IOUtils, Web.HTTPApp,
  Winapi.ActiveX, Data.DB, Data.Win.ADODB;

type
  TWebModule1 = class(TWebModule)
    procedure WebModule1DefaultHandlerAction(Sender: TObject;
      Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
  end;

var
  WebModuleClass: TComponentClass = TWebModule1;

implementation

uses
  CourseView;

{$R *.dfm}

const
  { Запрос без параметров от пользователя: SQL-инъекция невозможна }
  SQL_COURSES = 'SELECT Title, Subject, Grade, Hours FROM dbo.Courses ORDER BY Title';

{ Настройки хранятся в SchoolSkillsWeb.ini рядом с DLL, а не в исходном коде:
  [Database] ConnectionString — строка подключения ADO;
  [Log] ErrorFile — локальный журнал ошибок (пусто — журнал не ведётся). }
function ReadSetting(const Section, Key: string): string;
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create(ChangeFileExt(GetModuleName(HInstance), '.ini'));
  try
    Result := Ini.ReadString(Section, Key, '');
  finally
    Ini.Free;
  end;
end;

{ Техническое описание ошибки записывается только в локальный журнал
  администратора; посетитель сайта его не видит. }
procedure LogError(E: Exception);
var
  FileName: string;
begin
  try
    FileName := ReadSetting('Log', 'ErrorFile');
    if FileName = '' then
      Exit;
    ForceDirectories(ExtractFileDir(FileName));
    TFile.AppendAllText(FileName,
      FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + '  ' +
      E.ClassName + ': ' + E.Message + sLineBreak, TEncoding.UTF8);
  except
    { Сбой записи журнала не должен влиять на ответ посетителю }
  end;
end;

procedure TWebModule1.WebModule1DefaultHandlerAction(Sender: TObject;
  Request: TWebRequest; Response: TWebResponse; var Handled: Boolean);
var
  HR: HResult;
  Conn: TADOConnection;
  Qry: TADOQuery;
  Rows, Html: string;
begin
  { Потоки IIS не инициализируют COM, а ADO — COM-библиотека }
  HR := CoInitializeEx(nil, COINIT_MULTITHREADED);
  try
    Conn := TADOConnection.Create(nil);
    Qry := TADOQuery.Create(nil);
    try
      try
        Conn.ConnectionString := ReadSetting('Database', 'ConnectionString');
        Conn.LoginPrompt := False;
        Conn.Connected := True;
        Qry.Connection := Conn;
        Qry.SQL.Text := SQL_COURSES;
        Qry.Open;
        Rows := '';
        while not Qry.Eof do
        begin
          Rows := Rows + CourseRow(Qry.FieldByName('Title').AsString,
            Qry.FieldByName('Subject').AsString,
            Qry.FieldByName('Grade').AsInteger,
            Qry.FieldByName('Hours').AsInteger);
          Qry.Next;
        end;
        Html := CoursesPage(Rows);
      except
        on E: Exception do
        begin
          LogError(E);                  { подробности — только в журнал }
          Response.StatusCode := 500;
          Html := ErrorPage;            { посетителю — нейтральное сообщение }
        end;
      end;
    finally
      Qry.Free;
      Conn.Free;
    end;
  finally
    if (HR = S_OK) or (HR = S_FALSE) then
      CoUninitialize;
  end;
  { Явная передача ответа в UTF-8 (поток освобождается объектом Response) }
  Response.ContentType := 'text/html; charset=utf-8';
  Response.FreeContentStream := True;
  Response.ContentStream := TStringStream.Create(Html, TEncoding.UTF8);
  Response.ContentLength := Response.ContentStream.Size;
  Handled := True;
end;

end.
