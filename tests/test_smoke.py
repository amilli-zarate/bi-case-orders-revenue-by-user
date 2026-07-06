import importlib.util
import re
import unittest
from pathlib import Path

import pandas as pd


ROOT = Path(__file__).resolve().parents[1]


def load_etl_module():
    module_path = ROOT / "src" / "excel_to_postgres.py"
    spec = importlib.util.spec_from_file_location("excel_to_postgres", module_path)
    module = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(module)
    return module


class PortfolioRepositorySmokeTest(unittest.TestCase):
    def test_expected_project_files_exist(self):
        expected_files = [
            "README.md",
            "requirements.txt",
            ".env.example",
            "data/raw/case_bi_source.xlsx",
            "docs/case_prompt.pdf",
            "docs/data_dictionary.md",
            "docs/methodology.md",
            "docs/portfolio_summary.md",
            "reports/powerbi_report_AmilliZarate.pbix",
            "reports/report_presentation_AmilliZarate.pptx",
            "src/excel_to_postgres.py",
            "sql/00_clean_raw_tables.sql",
            "sql/01_partner_order_rollup.sql",
            "sql/02_weekly_metrics_table.sql",
            "sql/03_dashboard_views.sql",
        ]

        for relative_path in expected_files:
            with self.subTest(relative_path=relative_path):
                self.assertTrue((ROOT / relative_path).is_file())

    def test_workbook_has_expected_sheets_and_data(self):
        workbook = ROOT / "data" / "raw" / "case_bi_source.xlsx"
        sheets = pd.read_excel(workbook, sheet_name=None, header=None)

        self.assertEqual(set(sheets), {"registros_Unicos", "pedidos_unicos"})
        self.assertGreaterEqual(len(sheets["registros_Unicos"]), 5_200)
        self.assertGreaterEqual(len(sheets["pedidos_unicos"]), 4_800)
        self.assertIn("Id_Socio", sheets["registros_Unicos"].astype(str).values)
        self.assertIn("ID Pedido", sheets["pedidos_unicos"].astype(str).values)

    def test_etl_helpers_normalize_names_and_validate_schema(self):
        etl = load_etl_module()

        self.assertEqual(etl.normalize_name("Total $"), "total")
        self.assertEqual(etl.normalize_name("Fecha Pedido"), "fecha_pedido")
        self.assertEqual(etl.normalize_name("Álvaro Obregón"), "alvaro_obregon")
        self.assertEqual(etl.deduplicate_columns(["id", "id", "total"]), ["id", "id_1", "total"])
        self.assertEqual(etl.validate_schema_name("bi_case_raw"), "bi_case_raw")

        with self.assertRaises(ValueError):
            etl.validate_schema_name("bi-case-raw")

    def test_sql_files_expose_expected_objects(self):
        sql_text = "\n".join(path.read_text(encoding="utf-8") for path in sorted((ROOT / "sql").glob("*.sql")))

        expected_patterns = [
            r"CREATE\s+SCHEMA\s+partners",
            r"CREATE\s+TABLE\s+partners\.pedidos",
            r"CREATE\s+OR\s+REPLACE\s+FUNCTION\s+orders_over",
            r"CREATE\s+TABLE\s+weeks\.outcomes",
            r"CREATE\s+OR\s+REPLACE\s+VIEW\s+wau",
            r"CREATE\s+OR\s+REPLACE\s+VIEW\s+ticket_promedio",
        ]

        for pattern in expected_patterns:
            with self.subTest(pattern=pattern):
                self.assertRegex(sql_text, pattern)

    def test_markdown_does_not_reference_local_desktop_paths(self):
        for markdown_file in ROOT.rglob("*.md"):
            text = markdown_file.read_text(encoding="utf-8")
            with self.subTest(markdown_file=markdown_file.relative_to(ROOT)):
                self.assertNotIn("C:\\Users\\", text)
                self.assertNotIn("Desktop\\", text)

    def test_readme_referenced_project_paths_exist(self):
        readme = (ROOT / "README.md").read_text(encoding="utf-8")
        referenced_paths = re.findall(r"`((?:data|docs|reports|sql|src|tests)/[^`]+)`", readme)

        for relative_path in referenced_paths:
            cleaned_path = relative_path.rstrip("/")
            with self.subTest(relative_path=relative_path):
                self.assertTrue((ROOT / cleaned_path).exists())


if __name__ == "__main__":
    unittest.main()
