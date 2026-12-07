#!/usr/bin/env bash
# Запуск всех доступных тестов. Для кейсов 3-4 нужен MS SQL Server:
#   export MSSQL_HOST=localhost MSSQL_USER=sa MSSQL_PASSWORD=...
# Для тестов Delphi-модулей нужен Free Pascal 3.2+ (fpc).
cd "$(dirname "$0")/.."
STATUS=0
echo "== Python: кейсы 1-4 =="
PYTHONIOENCODING=utf-8 python3 -m unittest -v tests/test_case01.py tests/test_case02.py \
  tests/test_case03_sql.py tests/test_case04_sql.py 2>&1 | tee /tmp/ss_py.log || STATUS=1
grep -q "FAILED" /tmp/ss_py.log && STATUS=1
if grep -q "skipped" /tmp/ss_py.log; then
  echo "ВНИМАНИЕ: SQL-тесты пропущены — MS SQL Server недоступен (BLOCKED)"; STATUS=2
fi
echo "== FPC: CourseView.pas (кейс 4) =="
OUT=$(mktemp -d)
if fpc -Mdelphiunicode -Fucase_04/delphi -FU"$OUT" -FE"$OUT" tests/test_courseview.dpr >/dev/null; then
  LANG=C.UTF-8 "$OUT/test_courseview" || STATUS=1
else
  echo "FAIL: test_courseview.dpr не компилируется"; STATUS=1
fi
echo "== FPC: синтаксис WebModuleUnit.pas со стабами WebBroker/ADO =="
fpc -Mdelphiunicode -Futests/fpc_stubs -FU"$OUT" -vewn case_04/delphi/WebModuleUnit.pas > "$OUT/wm.log" 2>&1 || STATUS=1
grep -E "Error|Fatal|lines compiled" "$OUT/wm.log"
echo "== Итог: код $STATUS (0 — всё пройдено, 1 — есть ошибки, 2 — часть тестов не запускалась) =="
exit $STATUS
