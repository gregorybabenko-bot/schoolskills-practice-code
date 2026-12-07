program test_courseview;
{ Автономный тест модуля CourseView.pas (компилируется FPC -Mdelphiunicode
  или Delphi как консольное приложение). }
{$APPTYPE CONSOLE}
uses {$IFDEF UNIX} cwstring, {$ENDIF} SysUtils, CourseView;
var Fails: Integer = 0;
procedure Check(const Name: string; Cond: Boolean);
begin
  if Cond then WriteLn('PASS  ', Name) else begin WriteLn('FAIL  ', Name); Inc(Fails); end;
end;
var P: string;
begin
  Check('HtmlEscape экранирует <script>',
    HtmlEscape('<script>alert("x")</script>') = '&lt;script&gt;alert(&quot;x&quot;)&lt;/script&gt;');
  Check('HtmlEscape экранирует & и апостроф', HtmlEscape('A&B''') = 'A&amp;B&#39;');
  Check('CourseRow формирует строку таблицы',
    CourseRow('Python', 'Информатика', 8, 48) =
    '<tr><td>Python</td><td>Информатика</td><td>8</td><td>48</td></tr>');
  P := CoursesPage(CourseRow('Курс', 'Предмет', 9, 64));
  Check('CoursesPage содержит таблицу и данные', (Pos('<table', P) > 0) and (Pos('<td>Курс</td>', P) > 0));
  Check('CoursesPage содержит meta charset=utf-8', Pos('<meta charset="utf-8">', P) > 0);
  Check('CoursesPage при пустом списке выводит сообщение', Pos('Курсы пока не добавлены', CoursesPage('')) > 0);
  Check('ErrorPage не раскрывает технические детали', (Pos('Exception', ErrorPage) = 0) and (Pos('недоступен', ErrorPage) > 0));
  WriteLn('Итого ошибок: ', Fails);
  if Fails > 0 then Halt(1);
end.
