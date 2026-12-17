# Data Engineering: PySpark and SQL

This is the **PySpark** and **SQL** part of my data engineering learning. Databricks and other data engineering topics are not covered yet.

It is a fully containerized development environment with a Spark standalone cluster, Delta Lake, S3-compatible object storage, a persistent Hive metastore, and Postgres. Everything runs in Docker: no local Python, Java, or virtual environment required.

## Stack

| Component | Version | Purpose |
|---|---|---|
| Apache Spark (PySpark) | 4.3.0 | Distributed processing, standalone cluster (1 master, 2 workers) |
| Delta Lake | 4.5.0 | ACID tables on object storage |
| Python | 3.12 | Driver and executors share one image, so versions always match |
| Java | OpenJDK 21 | Spark runtime |
| JupyterLab | 4.x | Notebooks and Spark driver |
| Hive Metastore | 2.3 (embedded) | Persistent table catalog backed by Postgres |
| PostgreSQL | 17 | Metastore database, JDBC practice database and SQL course database |
| RustFS | 1.0.7 | S3-compatible object storage (MinIO alternative) |

## Architecture

```mermaid
flowchart LR
    dev[VS Code / Browser] --> jupyter[JupyterLab<br/>Spark driver]
    jupyter --> master[Spark Master]
    master --> w1[Spark Worker 1]
    master --> w2[Spark Worker 2]
    jupyter <--> w1
    jupyter <--> w2
    jupyter --> pg[(PostgreSQL<br/>metastore + analytics)]
    w1 --> s3[(RustFS S3<br/>warehouse / landing / lakehouse)]
    w2 --> s3
    jupyter --> s3
    w1 --> events[(spark-events)]
    w2 --> events
    jupyter --> events
    events --> history[Spark History Server]
```

## Prerequisites

- Docker Desktop (or Docker Engine) with Compose v2
- At least 8 GB RAM allocated to Docker
- VS Code with the [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension (recommended)

## Quick Start

```bash
git clone https://github.com/DataRohit/Data-Engineering.git
cd Data-Engineering
cp .env.example .env
docker compose up -d --wait
```

On Windows PowerShell, use `Copy-Item .env.example .env` instead of `cp`.

The first run builds the Spark image (a few minutes). Later starts take about 15 seconds.

Open JupyterLab at http://localhost:8888 and enter the `JUPYTER_TOKEN` from `.env`.

## Services

| Service | URL | Credentials (from `.env`) |
|---|---|---|
| JupyterLab | http://localhost:8888 | `JUPYTER_TOKEN` |
| Spark Master UI | http://localhost:8080 | |
| Spark Worker 1 UI | http://localhost:8081 | |
| Spark Worker 2 UI | http://localhost:8082 | |
| Spark History Server | http://localhost:18080 | |
| Spark Application UI | http://localhost:4040 | Available while a session is running |
| Object Store Console | http://localhost:9001 | `S3_ACCESS_KEY` / `S3_SECRET_KEY` |
| Object Store S3 API | http://localhost:9000 | `S3_ACCESS_KEY` / `S3_SECRET_KEY` |
| PostgreSQL | `localhost:5432` | `POSTGRES_USER` / `POSTGRES_PASSWORD` |

Inside the Docker network, services reach each other by name: `spark-master:7077`, `object-store:9000`, `postgres:5432`.

## Development with VS Code

There is no local virtual environment. VS Code runs inside the `jupyter` container through Dev Containers, so the interpreter, IntelliSense, Ruff, ty, pytest and notebooks all use the container's Python with PySpark installed.

1. Open the project folder in VS Code.
2. Install the recommended **Dev Containers** extension when prompted.
3. Press `Ctrl+Shift+P` (`Cmd+Shift+P` on macOS) and run **Dev Containers: Reopen in Container**.

The container comes with these extensions preinstalled: Python, Pylance, Jupyter, Ruff, ty, Even Better TOML and YAML. Ruff formats and organizes imports on save. The VS Code server is stored in a Docker volume, so reopening is fast.

## Project Structure

```
.
├── .devcontainer/            VS Code Dev Container definition
├── data/
│   ├── raw/                  Local input files (shared with all Spark nodes)
│   └── processed/            Local output files
├── docker/
│   ├── object-store/         Bucket bootstrap script
│   ├── postgres/
│   │   ├── initdb/           Database initialization
│   │   └── metastore/        Hive metastore schema
│   └── spark/
│       ├── conf/             spark-defaults, hive-site, log4j2
│       ├── Dockerfile        Shared image for all Spark roles and Jupyter
│       ├── entrypoint.sh     Role switch: master | worker | history | jupyter
│       └── requirements.txt  Python dependencies
├── jobs/                     PySpark jobs for spark-submit
├── notebooks/
│   ├── pyspark/              PySpark course
│   └── sql/                  SQL course
├── sqlkit/                   %%sql cells and the sample shop database
├── tests/                    pytest suite
├── docker-compose.yml
├── pyproject.toml            Ruff and pytest configuration
└── .env.example              Environment template
```

The project root is mounted at `/workspace` in the Jupyter container. `data/` and `jobs/` are also mounted on both workers at the same paths, so local file paths work across the cluster.

## Learning Notebooks

Two four-part courses with the same structure: concepts, basics, intermediate and advanced. Both are written in plain language, with technical terms explained as they come up.

### PySpark

The PySpark course is in `notebooks/pyspark/`. Run them in order; each one is self-contained, runs end to end on the local cluster, and ends with a cleanup cell that removes everything it created.

| Notebook | Covers | Runtime |
|---|---|---|
| `00_pyspark_concepts.ipynb` | Architecture, lazy evaluation, jobs/stages/tasks, shuffles, partitions, Catalyst, AQE, memory model, join strategies, file and table formats, lakehouse, data modelling, streaming concepts, production, tuning, Spark 4, ecosystem, glossary, interview checklist | ~30 s |
| `01_pyspark_basics.ipynb` | Creating and inspecting DataFrames, schemas, columns, filtering, casting, string/number/date functions, nulls, aggregations, joins, unions, CSV/JSON/Parquet, Spark SQL, lazy evaluation, pandas interop | ~1 min |
| `02_pyspark_intermediate.ipynb` | Execution plans, partitioning, AQE, small files, caching, checkpointing, window functions, deduplication, structs/arrays/maps/JSON, pivot and rollup, join strategies, UDFs, corrupt records, metastore tables, parallel JDBC, advanced SQL, RDDs | ~2 min |
| `03_pyspark_advanced.ipynb` | Delta Lake (DML, MERGE, time travel, schema evolution, change data feed, OPTIMIZE, VACUUM), SCD Type 2, Structured Streaming, skew and salting, bucketing and CBO, pandas function APIs, VARIANT, pipe SQL, Python data sources and UDTFs, data quality, testing, an incremental medallion pipeline | ~5 min |

Stop a notebook's session (its last cell, or restart the kernel) before running the next one: an open session holds all of the cluster's cores.

### SQL

The SQL course is in `notebooks/sql/` and runs on the PostgreSQL container. It needs no Spark session. Each notebook loads its own sample data (a small online shop) and removes it at the end.

| Notebook | Covers |
|---|---|
| `00_sql_concepts.ipynb` | Tables and keys, the order SQL runs in, NULL, data types, constraints, normalization, OLTP and OLAP, star schema, query plans, indexes, transactions, isolation, dialects, glossary, interview checklist |
| `01_sql_basics.ipynb` | SELECT, WHERE, LIKE, NULL, sorting, CASE, text/number/date functions, GROUP BY, HAVING, all joins, UNION, creating tables, INSERT/UPDATE/DELETE |
| `02_sql_intermediate.ipynb` | Subqueries, CTEs, window functions, deduplication, pivots, ROLLUP/CUBE, filling date gaps, join fan-out, arrays, JSON, regex, ALTER, ON CONFLICT, MERGE, savepoints, views, COPY |
| `03_sql_advanced.ipynb` | Recursive CTEs, LATERAL, gaps and islands, sessions, funnels, cohorts, percentiles, EXPLAIN ANALYZE, indexes, partitioning, locks and isolation with two connections, functions, triggers, permissions, SCD Type 2, data checks, a bronze/silver/gold pipeline |

Each one runs in under 15 seconds. The last three end with practice exercises and hidden answers.

Run one SQL notebook at a time, because they all use the same `shop` schema. Running a setup or cleanup cell deletes and recreates everything in that schema, so don't keep your own tables there.

## Usage

### Spark session

Cluster, Delta Lake, S3 and metastore settings are preconfigured in `docker/spark/conf/spark-defaults.conf`, so a session needs no extra configuration:

```python
from pyspark.sql import SparkSession

spark = SparkSession.builder.appName("my-app").enableHiveSupport().getOrCreate()
```

### Delta tables in the metastore

```python
spark.sql("CREATE DATABASE IF NOT EXISTS bronze")
df.write.format("delta").mode("overwrite").saveAsTable("bronze.orders")
spark.table("bronze.orders").show()
```

Tables are stored under `s3a://warehouse/` and persist across restarts.

### Object storage

```python
df.write.mode("overwrite").parquet("s3a://landing/orders/")
spark.read.parquet("s3a://landing/orders/").show()
```

### Local files

```python
spark.read.option("header", True).csv("/workspace/data/raw/orders.csv")
```

### PostgreSQL over JDBC

```python
url = "jdbc:postgresql://postgres:5432/analytics"
props = {"user": "dataeng", "password": "dataeng", "driver": "org.postgresql.Driver"}

df.write.jdbc(url, "public.orders", mode="overwrite", properties=props)
spark.read.jdbc(url, "public.orders", properties=props).show()
```

### SQL in a notebook

```python
from sqlkit import start

start()
```

After that, any cell that starts with `%%sql` runs on PostgreSQL:

```sql
%%sql
SELECT name, price FROM products ORDER BY price DESC LIMIT 3;
```

| Option | What it does |
|---|---|
| `%%sql --time` | Shows how long the query took |
| `%%sql --error` | For a cell that should fail: shows the error and carries on |
| `%%sql bob` | Uses a second connection named `bob`, to practise locks and isolation |

### SQL in a terminal

Load the sample shop database:

```bash
docker compose exec jupyter python -m sqlkit
```

Open `psql`, then run `SET search_path = shop;`:

```bash
docker compose exec postgres sh -c 'psql -U $POSTGRES_USER -d $POSTGRES_DB'
```

### Submitting jobs

```bash
docker compose exec jupyter spark-submit jobs/my_job.py
```

### Spark SQL shell and PySpark REPL

```bash
docker compose exec jupyter spark-sql
docker compose exec jupyter pyspark
```

### Tests and linting

```bash
docker compose exec jupyter pytest
docker compose exec jupyter ruff check .
docker compose exec jupyter ruff format .
docker compose exec jupyter ty check jobs sqlkit tests
```

## Configuration

All settings live in `.env`. The main variables:

| Variable | Default | Description |
|---|---|---|
| `PYSPARK_VERSION` | `4.3.0` | PySpark version baked into the image |
| `DELTA_VERSION` | `4.5.0` | Delta Lake version (must match PySpark) |
| `SPARK_WORKER_CORES` | `2` | Cores per worker |
| `SPARK_WORKER_MEMORY` | `2g` | Memory per worker |
| `JUPYTER_TOKEN` | `change-me` | JupyterLab access token |
| `POSTGRES_DB` | `analytics` | Practice database |
| `METASTORE_DB` | `metastore` | Hive metastore database |
| `S3_BUCKETS` | `warehouse,landing,lakehouse` | Buckets created on startup |

Executor defaults (1 core, 1 GB each) are set in `spark-defaults.conf`. Override them per session:

```python
SparkSession.builder.config("spark.executor.memory", "2g").getOrCreate()
```

After changing versions or Python dependencies, rebuild:

```bash
docker compose build
docker compose up -d --wait
```

## Common Commands

| Task | Command |
|---|---|
| Start | `docker compose up -d --wait` |
| Stop | `docker compose down` |
| Status | `docker compose ps` |
| Logs | `docker compose logs -f spark-master` |
| Shell in Jupyter container | `docker compose exec jupyter bash` |
| Rebuild image | `docker compose build` |
| Reset all data | `docker compose down -v` |

`docker compose down -v` deletes the Postgres, object store and event log volumes. The metastore schema and buckets are recreated on the next start.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Port already in use | Change the matching `*_PORT` variable in `.env` |
| Executors stay in `WAITING` | Another session is holding all cores. Stop it with `spark.stop()` or restart the kernel |
| `Database ... already exists` stack trace in logs | Harmless Hive metastore message for `CREATE DATABASE IF NOT EXISTS` |
| `CAST_INVALID_INPUT`, `INVALID_ARRAY_INDEX`, `DIVIDE_BY_ZERO` | Spark 4 runs in ANSI mode: use `try_cast`, `try_to_timestamp`, `try_divide` and `F.get(array, i)` where bad input is expected |
| `UNBOUND_SQL_PARAMETER` with `spark.sql(..., args=...)` | The `:name` / `?` parameter markers fail while the Delta extension is loaded (Spark 4.3 + Delta 4.5). Use `spark.sql("... {value}", value=x)` placeholders instead |
| ``Cell magic `%%sql` not found`` | Run the notebook's setup cell first (`from sqlkit import finish, start`, then `start()`) |
| `The shop tables are in use` | Another SQL notebook is open with an unfinished transaction. Restart its kernel |
| `FutureWarning` about pandas | Pandas is pinned below 3.0 for PySpark compatibility; rebuild the image if it appears |
| Shell scripts fail with `\r` errors | Line endings are enforced by `.gitattributes`. Re-clone or run `git add --renormalize .` |
| Out-of-memory errors | Increase Docker memory, or lower `SPARK_WORKER_MEMORY` and executor memory |

## License

The code in this repository is released under the [MIT License](LICENSE). The Hive metastore schema in [docker/postgres/metastore](docker/postgres/metastore) comes from Apache Hive and stays under the Apache License 2.0; see its [NOTICE](docker/postgres/metastore/NOTICE).
