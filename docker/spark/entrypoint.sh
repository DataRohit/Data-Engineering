#!/usr/bin/env bash
set -euo pipefail

role="${1:-jupyter}"

case "${role}" in
  master)
    exec spark-class org.apache.spark.deploy.master.Master \
      --host "${SPARK_MASTER_HOST:-spark-master}" \
      --port "${SPARK_MASTER_PORT:-7077}" \
      --webui-port "${SPARK_MASTER_WEBUI_PORT:-8080}"
    ;;
  worker)
    exec spark-class org.apache.spark.deploy.worker.Worker \
      --webui-port "${SPARK_WORKER_WEBUI_PORT:-8081}" \
      --work-dir /opt/spark-work \
      "${SPARK_MASTER_URL:-spark://spark-master:7077}"
    ;;
  history)
    exec spark-class org.apache.spark.deploy.history.HistoryServer
    ;;
  jupyter)
    exec jupyter lab \
      --ip=0.0.0.0 \
      --port="${JUPYTER_PORT:-8888}" \
      --no-browser \
      --ServerApp.root_dir=/workspace \
      --IdentityProvider.token="${JUPYTER_TOKEN:-}"
    ;;
  *)
    exec "$@"
    ;;
esac
