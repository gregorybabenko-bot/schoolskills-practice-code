import os, sys, unittest
sys.path.insert(0, os.path.dirname(__file__))
import mssql_util as m

BASE = os.path.join(os.path.dirname(__file__), "..", "case_03")


@unittest.skipUnless(m.server_available(), "MS SQL Server недоступен (BLOCKED)")
class TestTourismDB(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        m.drop_database("Tourism")
        m.run_script(os.path.join(BASE, "tourism_create.sql"))
        m.run_script(os.path.join(BASE, "tourism_test_data.sql"))
        cls.conn = m.connect("Tourism")

    @classmethod
    def tearDownClass(cls):
        cls.conn.close()

    def q(self, sql, *args):
        cur = self.conn.cursor()
        cur.execute(sql, args or None)
        return cur.fetchall() if cur.description else cur.rowcount

    def test_01_five_tables(self):
        names = {r[0] for r in self.q("SELECT name FROM sys.tables")}
        self.assertEqual(names, {"Countries", "Services", "Clients", "Managers", "Orders"})

    def test_02_primary_keys_everywhere(self):
        n = self.q("SELECT COUNT(*) FROM sys.key_constraints WHERE type = 'PK'")[0][0]
        self.assertEqual(n, 5)

    def test_03_foreign_keys_only_from_variable_table(self):
        rows = self.q("""SELECT OBJECT_NAME(parent_object_id), OBJECT_NAME(referenced_object_id)
                         FROM sys.foreign_keys""")
        self.assertEqual({r[0] for r in rows}, {"Orders"})
        self.assertEqual({r[1] for r in rows}, {"Countries", "Services", "Clients", "Managers"})

    def test_04_insert_and_select_join(self):
        rows = self.q("""SELECT c.FullName, co.CountryName, t.ServiceName, v.Price
                         FROM Orders v JOIN Clients c ON c.ClientID = v.ClientID
                         JOIN Countries co ON co.CountryID = v.CountryID
                         JOIN Services t ON t.ServiceID = v.ServiceID
                         ORDER BY v.OrderID""")
        self.assertEqual(len(rows), 2)
        self.assertEqual(rows[0][:3], ("Иванов Иван Иванович", "Турция", "Пляжный отдых"))

    def test_05_update(self):
        self.q("UPDATE Orders SET Price = 90000 WHERE OrderID = 1")
        self.assertEqual(float(self.q("SELECT Price FROM Orders WHERE OrderID = 1")[0][0]), 90000.0)

    def test_06_delete(self):
        self.q("""INSERT INTO Orders (OrderDate, StartDate, Days, Price, CountryID, ServiceID, ClientID, ManagerID)
                  VALUES ('2024-07-10', '2024-09-01', 3, 30000, 3, 2, 1, 1)""")
        vid = self.q("SELECT MAX(OrderID) FROM Orders")[0][0]
        self.q("DELETE FROM Orders WHERE OrderID = %s", vid)
        self.assertEqual(self.q("SELECT COUNT(*) FROM Orders WHERE OrderID = %s", vid)[0][0], 0)

    def test_07_fk_rejects_missing_reference(self):
        with self.assertRaises(Exception) as ctx:
            self.q("""INSERT INTO Orders (OrderDate, StartDate, Days, Price, CountryID, ServiceID, ClientID, ManagerID)
                      VALUES ('2024-07-10', '2024-09-01', 3, 30000, 999, 1, 1, 1)""")
        self.assertIn("FOREIGN KEY", str(ctx.exception))

    def test_08_fk_rejects_delete_of_used_dictionary_row(self):
        with self.assertRaises(Exception) as ctx:
            self.q("DELETE FROM Countries WHERE CountryID = 2")
        self.assertIn("REFERENCE", str(ctx.exception))

    def test_09_check_constraint(self):
        with self.assertRaises(Exception):
            self.q("""INSERT INTO Orders (OrderDate, StartDate, Days, Price, CountryID, ServiceID, ClientID, ManagerID)
                      VALUES ('2024-07-10', '2024-09-01', 0, 30000, 1, 1, 1, 1)""")

    def test_10_start_before_order_rejected(self):
        with self.assertRaises(Exception):
            self.q("""INSERT INTO Orders (OrderDate, StartDate, Days, Price, CountryID, ServiceID, ClientID, ManagerID)
                      VALUES ('2024-08-01', '2024-07-01', 5, 1000, 1, 1, 1, 1)""")


if __name__ == "__main__":
    unittest.main(verbosity=2)
