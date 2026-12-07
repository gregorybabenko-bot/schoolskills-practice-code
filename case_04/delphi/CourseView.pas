unit CourseView;

{ Формирование HTML. Вынесено в отдельный модуль без зависимостей от
  WebBroker и ADO, чтобы его можно было проверить автономно. }

interface

function HtmlEscape(const S: string): string;
function CourseRow(const Title, Subject: string; Grade, Hours: Integer): string;
function CoursesPage(const Rows: string): string;
function ErrorPage: string;

implementation

uses
  SysUtils;

function HtmlEscape(const S: string): string;
begin
  Result := StringReplace(S, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
  Result := StringReplace(Result, '''', '&#39;', [rfReplaceAll]);
end;

function CourseRow(const Title, Subject: string; Grade, Hours: Integer): string;
begin
  Result := '<tr><td>' + HtmlEscape(Title) + '</td><td>' + HtmlEscape(Subject) +
    '</td><td>' + IntToStr(Grade) + '</td><td>' + IntToStr(Hours) + '</td></tr>';
end;

function PageStart: string;
begin
  Result := '<!DOCTYPE html><html><head><meta charset="utf-8">' +
    '<title>SchoolSkills.pro</title></head><body><h1>SchoolSkills.pro</h1>';
end;

function CoursesPage(const Rows: string): string;
begin
  Result := PageStart + '<h2>Образовательные курсы</h2>';
  if Rows = '' then
    Result := Result + '<p>Курсы пока не добавлены.</p>'
  else
    Result := Result + '<table border="1"><tr><th>Курс</th><th>Предмет</th>' +
      '<th>Класс</th><th>Часов</th></tr>' + Rows + '</table>';
  Result := Result + '</body></html>';
end;

function ErrorPage: string;
begin
  Result := PageStart + '<p>Сервис временно недоступен: нет подключения к базе данных.</p>' +
    '</body></html>';
end;

end.
