#!make

SHELL := /bin/bash
export DUMP_FILE CONFIRM_DB_RESTORE

.PHONY: db-restore

server:
	@python manage.py runserver 0.0.0.0:8001

worker:
	@python -m celery -A core.worker worker -B -l INFO

fmt:
	@pre-commit run --all-files

fmt-unstaged:
	@pre-commit run --files $(shell git diff --name-only)

test:
	@pytest -n auto --maxfail=3

freeze-requirements:
	@pip-compile --resolver=backtracking requirements.in --generate-hashes
	@pip-compile --resolver=backtracking dev-requirements.in --generate-hashes

run-all:
	rm -rf .parcel-cache
	honcho start -f Procfile.dev

db-restore:
	docker compose --env-file /dev/null exec -T postgres pg_restore --list < "$$DUMP_FILE" > /dev/null
	docker compose --env-file /dev/null exec -T postgres dropdb --username=apilos --maintenance-db=postgres --if-exists --force apilos
	docker compose --env-file /dev/null exec -T postgres createdb --username=apilos --maintenance-db=postgres --owner=apilos apilos
	docker compose --env-file /dev/null exec -T postgres pg_restore --username=apilos --dbname=apilos --no-owner --no-acl --exit-on-error < "$$DUMP_FILE"

init-dev:
	cp .env.template .env
	cp .env.test .env.test.local
	pip install -r requirements.txt -r dev-requirements.txt
	npm install
	docker-compose up -d
	make db-restore
