FROM harbor-cds.sully-group.fr/proxy_cache/library/node:26 AS base_node

FROM harbor-cds.sully-group.fr/proxy_cache/library/python:3.12-slim AS base

RUN apt update \
    && apt install -y --no-install-recommends libatomic1 libxml2 libxslt1.1 libreoffice \
    && rm -rf /var/lib/apt/lists/*

FROM base AS local

COPY --from=base_node /usr/local/ /usr/local/

# Add wsl user as app user to avoid permission issues when mounting volumes in WSL2
ARG UID=1000
ARG GID=1000
RUN groupadd --gid $GID app \
    && useradd --uid $UID --gid $GID --create-home app

USER app

WORKDIR /app

ENV PATH="/app/.venv/bin:$PATH"

CMD ["tail", "-f", "/dev/null"]

FROM base AS build_deps

COPY --from=base_node /usr/local/ /usr/local/

ARG DEPLOYMENT_DIR=/app
WORKDIR ${DEPLOYMENT_DIR}

COPY --exclude=.docker \
     --exclude=.github \
     --exclude=Makefile \
     --exclude=.gitlab-ci.yml \
     . .

RUN pip install --no-cache-dir -r requirements.txt
RUN npm i

FROM base AS rancher

ARG DEPLOYMENT_DIR=/app
WORKDIR ${DEPLOYMENT_DIR}

COPY --from=build_deps $DEPLOYMENT_DIR $DEPLOYMENT_DIR
COPY --chmod=755 .docker/app/rancher/entrypoint.sh /usr/local/bin/entrypoint

ENTRYPOINT ["entrypoint"]
CMD ["gunicorn","core.wsgi:application","--bind", "0.0.0.0:8080","--workers", "4","--timeout", "60","--access-logfile", "-","--error-logfile", "-"]
