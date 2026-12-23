"""An application commits Iceberg data together with rows of its own: PyIceberg writes
the data files, request() commits them in the application's transaction, and PyIceberg
reads the table over HTTP. Runs with the fixtures of Lakekeeper's PyIceberg tests."""

import subprocess

import pyarrow as pa
from pyiceberg.table import CommitTableRequest, CommitTableResponse, TableIdentifier


def sql(statements):
    psql = ["psql", "host=server user=postgres password=postgres", "-XAtq", "-v", "ON_ERROR_STOP=1"]
    return subprocess.run(psql, input=statements, stdout=subprocess.PIPE, text=True, check=True).stdout.strip()


def test_data_files_and_rows_commit_together(namespace):
    orders = pa.table({"id": [1, 2, 3]})
    name = (*namespace.name, "orders")
    namespace.pyiceberg_catalog.create_table(name, schema=orders.schema)
    sql("DROP TABLE IF EXISTS app; CREATE TABLE app (loaded int)")
    path = f"/catalog/v1/{namespace.warehouse.warehouse_id}/namespaces/{namespace.url_name}/tables/orders"

    def append(end):
        """Appends the orders in a transaction that also records them in app and that `end` ends."""

        def commit(table, requirements, updates):
            identifier = TableIdentifier(namespace=namespace.name, name="orders")
            body = CommitTableRequest(identifier=identifier, requirements=requirements, updates=updates)
            return CommitTableResponse.model_validate_json(sql(f"""
                BEGIN;
                INSERT INTO app VALUES ({len(orders)});
                SELECT body FROM pglakekeeper.request('POST', '{path}', $body${body.model_dump_json()}$body$,
                    '{{"authorization": "Bearer {namespace.warehouse.access_token}"}}');
                {end};"""))

        catalog = namespace.pyiceberg_catalog
        catalog.commit_table = commit
        catalog.load_table(name).append(orders)

    def committed():
        """The orders another client reads from the table, and what app records."""
        table = namespace.pyiceberg_catalog.load_table(name)
        return table.scan().to_arrow()["id"].to_pylist(), sql("SELECT loaded FROM app")

    append("ROLLBACK")
    assert committed() == ([], "")
    append("COMMIT")
    assert committed() == ([1, 2, 3], "3")
