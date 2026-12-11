FROM harbor-cds.sully-group.fr/proxy_cache/library/node:26 AS base_node

FROM harbor-cds.sully-group.fr/proxy_cache/library/python:3.12-slim AS base

# Installation of libreoffice and required libraries
RUN apt update \
    && apt install -y --no-install-recommends libatomic1 libxml2 libxslt1.1 libreoffice \
    && rm -rf /var/lib/apt/lists/*

# Stage for local development environment and CI lint and testing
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

# Default command for local development environment
# DO NOT CHANGE !
# If you want to run the python server, override the CMD in your Docker run command or Docker Compose file (compose.override.yaml)
# Keep the container running for new environnement to be installed and or for debugging purposes
CMD ["tail", "-f", "/dev/null"]

# Stage for building project production dependencies
FROM base AS build_deps

COPY --from=base_node /usr/local/ /usr/local/

ARG DEPLOYMENT_DIR=/app
WORKDIR ${DEPLOYMENT_DIR}

ENV PATH="/opt/venv/bin:$PATH"
RUN python -m venv /opt/venv

# Copy project sources excluding unnecessary files and directories for production build
COPY --exclude=.docker \
     --exclude=.github \
     --exclude=.gitlab-ci \
     --exclude=Makefile \
     --exclude=.gitlab-ci.yml \
     --exclude=docs \
     --exclude=**/tests \
     --exclude=**/*_for_tests.json \
     --exclude=media/** \
     --exclude=bin \
     --exclude=.env \
     --exclude=.env.test \
     --exclude=.env.test.local \
     --exclude=.eslintrc.js \
     --exclude=.gitignore \
     --exclude=dev-requirements.* \
     --exclude=sonar-project.properties \
     --exclude=.venv \
     --exclude=Procfile* \
     . .

RUN pip install --no-cache-dir -r requirements.txt
RUN npm i

# Stage for building the final production image with all dependencies installed excluding development dependencies
# This image will be used to run the application in production
# This stage does not include installators of any kind like npm
FROM base AS rancher

# Remove pip to avoid suspicious package installations in the production image
RUN rm /usr/local/bin/pip*

ARG DEPLOYMENT_DIR=/app
WORKDIR ${DEPLOYMENT_DIR}

ENV PATH="/opt/venv/bin:$PATH"

# Copy the previously built dependencies and project sources from the build_deps stage
COPY --from=build_deps /opt/venv /opt/venv
COPY --from=build_deps $DEPLOYMENT_DIR $DEPLOYMENT_DIR
# Copy the entrypoint script for the production image
COPY --chmod=755 .docker/app/rancher/entrypoint.sh /usr/local/bin/entrypoint

ENTRYPOINT ["entrypoint"]
CMD ["gunicorn","core.wsgi:application","--bind", "0.0.0.0:8080","--workers", "4","--timeout", "60","--access-logfile", "-","--error-logfile", "-"]
