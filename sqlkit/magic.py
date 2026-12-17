import html
import os
import time
from pathlib import Path

import psycopg
from IPython.core.getipython import get_ipython
from IPython.display import display

SHOP_FILE = Path(__file__).with_name("shop.sql")
MAX_ROWS = 50
BOOLEAN_OID = 16
NUMBER_OIDS = {20, 21, 23, 26, 700, 701, 1700}

sessions: dict[str, psycopg.Connection] = {}


class SqlError(Exception):
    def _render_traceback_(self):
        return [str(self)]


class Table:
    def __init__(self, names, kinds, rows, total):
        self.names = names
        self.kinds = kinds
        self.rows = rows
        self.total = total

    @property
    def footer(self):
        label = "row" if self.total == 1 else "rows"
        if self.total > len(self.rows):
            return f"{self.total} {label}, showing the first {len(self.rows)}"
        return f"{self.total} {label}"

    def __repr__(self):
        cells = [["NULL" if v is None else v for v in row] for row in self.rows]
        lines = [line for row in cells for line in row]
        if self.names == ["QUERY PLAN"]:
            return "\n".join(lines)
        widths = [max(len(v) for v in column) for column in zip(self.names, *cells, strict=True)]
        head = " | ".join(n.ljust(w) for n, w in zip(self.names, widths, strict=True))
        body = [
            " | ".join(
                v.rjust(w) if kind in NUMBER_OIDS else v.ljust(w)
                for v, w, kind in zip(row, widths, self.kinds, strict=True)
            )
            for row in cells
        ]
        rule = "-+-".join("-" * w for w in widths)
        return "\n".join([head, rule, *body, f"({self.footer})"])

    def _repr_html_(self):
        if self.names == ["QUERY PLAN"]:
            plan = "\n".join(html.escape(row[0]) for row in self.rows)
            return f'<pre style="text-align:left">{plan}</pre>'
        aligns = ["right" if kind in NUMBER_OIDS else "left" for kind in self.kinds]
        head = "".join(
            f'<th style="text-align:{align}">{html.escape(name)}</th>'
            for name, align in zip(self.names, aligns, strict=True)
        )
        body = "".join(
            "<tr>"
            + "".join(
                f'<td style="text-align:{align};white-space:pre-wrap">'
                + ('<i style="opacity:.55">NULL</i>' if v is None else html.escape(v))
                + "</td>"
                for v, align in zip(row, aligns, strict=True)
            )
            + "</tr>"
            for row in self.rows
        )
        return (
            f"<table><thead><tr>{head}</tr></thead><tbody>{body}</tbody></table>"
            f"<small>{self.footer}</small>"
        )


def connect():
    connection = psycopg.connect(
        host=os.environ.get("POSTGRES_HOST", "postgres"),
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        dbname=os.environ["POSTGRES_DB"],
        autocommit=True,
        options="-c search_path=shop,public -c timezone=UTC",
    )
    connection.add_notice_handler(show_notice)
    return connection


def show_notice(notice):
    if notice.severity_nonlocalized != "DEBUG":
        print(f"{notice.severity}: {notice.message_primary}")


def load_shop(connection):
    connection.execute("SET client_min_messages = warning; SET lock_timeout = '5s'")
    try:
        connection.execute(SHOP_FILE.read_text(encoding="utf-8"))
    except psycopg.errors.LockNotAvailable:
        raise SqlError(
            "The shop tables are in use. Restart the kernel of any other open SQL notebook, "
            "then run this cell again."
        ) from None
    connection.execute("RESET client_min_messages; RESET lock_timeout")


def table_counts(connection):
    names = connection.execute(
        "SELECT tablename FROM pg_tables WHERE schemaname = 'shop' ORDER BY tablename"
    ).fetchall()
    return [
        (name, connection.execute(f'SELECT count(*) FROM shop."{name}"').fetchone()[0])
        for (name,) in names
    ]


def decode(value, kind):
    if value is None:
        return None
    text = value.decode("utf-8")
    if kind == BOOLEAN_OID:
        return "true" if text == "t" else "false"
    return text


def read_table(cursor):
    result = cursor.pgresult
    kinds = [result.ftype(i) for i in range(result.nfields)]
    names = [column.name for column in cursor.description]
    shown = result.ntuples if names == ["QUERY PLAN"] else min(result.ntuples, MAX_ROWS)
    rows = [
        [decode(result.get_value(r, c), kinds[c]) for c in range(result.nfields)]
        for r in range(shown)
    ]
    return Table(names, kinds, rows, result.ntuples)


def describe_error(error):
    diag = error.diag
    parts = [f"ERROR: {diag.message_primary or error}"]
    if diag.message_detail:
        parts.append(f"DETAIL: {diag.message_detail}")
    if diag.message_hint:
        parts.append(f"HINT: {diag.message_hint}")
    return "\n".join(parts)


def run_sql(line, cell):
    options = line.split()
    expect_error = "--error" in options
    show_time = "--time" in options
    names = [option for option in options if not option.startswith("--")]
    unknown = [o for o in options if o.startswith("--") and o not in ("--error", "--time")]
    if unknown or len(names) > 1:
        raise SqlError("Usage: %%sql [session] [--error] [--time]")
    if not sessions:
        raise SqlError("Run the setup cell first: from sqlkit import start, then start()")

    name = names[0] if names else "main"
    if name not in sessions or sessions[name].closed:
        sessions[name] = connect()

    started = time.perf_counter()
    try:
        cursor = sessions[name].execute(cell)
    except psycopg.Error as error:
        message = describe_error(error)
        if expect_error:
            print(message)
            return
        raise SqlError(message) from None
    elapsed = time.perf_counter() - started

    while True:
        if cursor.description:
            display(read_table(cursor))
        elif cursor.statusmessage:
            print(cursor.statusmessage)
        if not cursor.nextset():
            break
    if show_time:
        print(f"Time: {elapsed * 1000:.1f} ms")
    if expect_error:
        raise SqlError("This cell was expected to fail, but it worked.")


def close_sessions():
    for connection in sessions.values():
        connection.close()
    sessions.clear()


def start():
    close_sessions()
    connection = connect()
    load_shop(connection)
    sessions["main"] = connection
    shell = get_ipython()
    if shell is None:
        raise SqlError("start() works inside a notebook. In a terminal, run: python -m sqlkit")
    shell.register_magic_function(run_sql, magic_kind="cell", magic_name="sql")
    version = connection.execute("SHOW server_version").fetchone()[0]
    print(f"Connected to PostgreSQL {version}, database {connection.info.dbname}, schema shop")
    for table, rows in table_counts(connection):
        print(f"  {table:<14}{rows:>6} rows")


def finish():
    close_sessions()
    with connect() as connection:
        connection.execute("SET client_min_messages = warning; DROP SCHEMA IF EXISTS shop CASCADE")
    print("Cleaned up: the shop schema is gone. Run start() to bring it back.")
