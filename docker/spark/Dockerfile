# syntax=docker/dockerfile:1.7

ARG PYTHON_VERSION=3.12

FROM python:${PYTHON_VERSION}-slim-trixie

ARG PYSPARK_VERSION=4.3.0
ARG DELTA_VERSION=4.5.0
ARG POSTGRES_JDBC_VERSION=42.7.15
ARG SPARK_UID=1000
ARG SPARK_GID=1000

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    JAVA_HOME=/opt/java \
    SPARK_HOME=/opt/spark \
    SPARK_CONF_DIR=/opt/spark-conf \
    PYSPARK_PYTHON=python3 \
    PYSPARK_DRIVER_PYTHON=python3

ENV PATH="${SPARK_HOME}/bin:${SPARK_HOME}/sbin:${PATH}"

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        openjdk-21-jre-headless \
        procps \
        tini \
        curl \
        ca-certificates \
        git \
        zsh \
        zsh-autosuggestions \
        zsh-syntax-highlighting \
    && rm -rf /var/lib/apt/lists/* \
    && ln -s "$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")" "${JAVA_HOME}"

RUN pip install "pyspark==${PYSPARK_VERSION}" "delta-spark==${DELTA_VERSION}" \
    && ln -s "$(python -c 'import os, pyspark; print(os.path.dirname(pyspark.__file__))')" "${SPARK_HOME}"

COPY requirements.txt /tmp/requirements.txt
RUN pip install -r /tmp/requirements.txt && rm /tmp/requirements.txt

RUN set -eux; \
    HADOOP_VERSION="$(ls "${SPARK_HOME}/jars" | sed -n 's/^hadoop-client-api-\(.*\)\.jar$/\1/p')"; \
    SCALA_BINARY="$(ls "${SPARK_HOME}/jars" | sed -n 's/^spark-core_\([0-9.]*\)-.*\.jar$/\1/p')"; \
    echo "" > /tmp/noop.py; \
    spark-submit \
        --master "local[1]" \
        --conf spark.jars.ivy=/tmp/ivy \
        --packages "io.delta:delta-spark_${SCALA_BINARY}:${DELTA_VERSION},org.apache.hadoop:hadoop-aws:${HADOOP_VERSION},org.postgresql:postgresql:${POSTGRES_JDBC_VERSION}" \
        /tmp/noop.py; \
    for jar in /tmp/ivy/jars/*.jar; do \
        artifact="$(basename "${jar}" | sed -E 's/^[^_]+_//; s/-[0-9][^-]*(-[A-Za-z0-9._]+)?\.jar$//')"; \
        case "${artifact}" in commons-logging|shims) continue ;; esac; \
        if ls "${SPARK_HOME}/jars" | grep -qE "^${artifact}-[0-9]"; then continue; fi; \
        cp "${jar}" "${SPARK_HOME}/jars/"; \
    done; \
    rm -rf /tmp/ivy /tmp/noop.py

RUN groupadd --gid "${SPARK_GID}" spark \
    && useradd --uid "${SPARK_UID}" --gid spark --create-home --shell /bin/zsh spark \
    && mkdir -p /opt/spark-events /opt/spark-work /workspace /home/spark/.vscode-server \
    && chown -R spark:spark /opt/spark-events /opt/spark-work /workspace /home/spark/.vscode-server

COPY --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh
COPY conf/ ${SPARK_CONF_DIR}/
COPY --chown=spark:spark zshrc /home/spark/.zshrc
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh ${SPARK_CONF_DIR}/* /home/spark/.zshrc

USER spark
WORKDIR /workspace

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
CMD ["jupyter"]
