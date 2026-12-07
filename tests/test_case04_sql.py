import os, re, secrets, sys, unittest
sys.path.insert(0, os.path.dirname(__file__))
import mssql_util as m

ROOT = os.path.join(os.path.dirname(__file__), "..", "case_04")


def delphi_query():
    """Берёт SQL-запрос ровно в том виде, в каком он записан в WebModuleUnit.pas."""
    with open(os.path.join(ROOT, "delphi", "WebModuleUnit.pas"), encoding="utf-8-sig") as fh:
        src = fh.read()
    return re.search(r"SQL_COURSES\s*=\s*'([^']*)'", src).group(1)


@unittest.skipUnless(m.server_available(), "MS SQL Server недоступен (BLOCKED)")
class TestSchoolSkillsDB(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        m.drop_database("SchoolSkills")
        m.run_script(os.path.join(ROOT, "sql", "schoolskills_create.sql"))

    def test_01_delphi_query_returns_courses(self):
        conn = m.connect("SchoolSkills")
        cur = conn.cursor()
        cur.execute(delphi_query())
        rows = cur.fetchall()
        conn.close()
        self.assertEqual(len(rows), 3)
        self.assertEqual([r[0] for r in rows], sorted(r[0] for r in rows))  # ORDER BY Title
        self.assertEqual(len(rows[0]), 4)  # Title, Subject, Grade, Hours

    def test_02_wrong_password_raises_error(self):
        with self.assertRaises(Exception):
            m.connect("SchoolSkills", password="wrong_password")

    def test_03_read_only_login(self):
        admin = m.connect("SchoolSkills")
        c = admin.cursor()
        pw = "Ro_" + secrets.token_hex(8) + "!"   # одноразовый пароль тестового входа
        c.execute(f"IF SUSER_ID('schoolskills_web') IS NULL CREATE LOGIN schoolskills_web WITH PASSWORD = N'{pw}' "
                  f"ELSE ALTER LOGIN schoolskills_web WITH PASSWORD = N'{pw}'")
        c.execute("IF USER_ID('schoolskills_web') IS NULL CREATE USER schoolskills_web FOR LOGIN schoolskills_web")
        c.execute("GRANT SELECT ON dbo.Courses TO schoolskills_web")
        admin.close()
        web = m.connect("SchoolSkills", user="schoolskills_web", password=pw)
        cur = web.cursor()
        cur.execute(delphi_query())
        self.assertEqual(len(cur.fetchall()), 3)
        with self.assertRaises(Exception):
            cur.execute("DELETE FROM dbo.Courses")
        web.close()

    def test_04_create_script_is_rerunnable(self):
        """Повторный запуск schoolskills_create.sql не падает и не дублирует данные."""
        m.run_script(os.path.join(ROOT, "sql", "schoolskills_create.sql"))
        conn = m.connect("SchoolSkills")
        cur = conn.cursor()
        cur.execute("SELECT COUNT(*) FROM dbo.Courses")
        self.assertEqual(cur.fetchone()[0], 3)
        conn.close()


if __name__ == "__main__":
    unittest.main(verbosity=2)
