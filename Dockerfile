FROM python:3.13-alpine3.24@sha256:bf12ecc0bea3f171d55145dd02c78b5eeb09f30ee2ac9cc2b4c9e4e8f5e30741 AS base

WORKDIR /app

COPY uv.lock pyproject.toml README.md LICENSE ./

RUN --mount=type=cache,target=/root/.cache \
    set -eux; \
    apk add --no-cache gcc musl-dev linux-headers python3-dev; \
    pip install --no-cache-dir 'uv==0.13.5'; \
    uv sync --locked --no-dev --no-install-project;

COPY scigateway_auth/ scigateway_auth/
COPY maintenance/ maintenance/

RUN --mount=type=cache,target=/root/.cache \
    set -eux; \
    uv sync --locked --no-dev

FROM base AS dev

WORKDIR /app

COPY .safety-policy.yml ./

ENV PATH="/app/.venv/bin:$PATH"
RUN --mount=type=cache,target=/root/.cache \
    set -eux; \
    uv sync --locked

CMD ["fastapi", "dev", "scigateway_auth/main.py", "--host", "0.0.0.0", "--port", "8000"]

EXPOSE 8000


FROM dev as test

WORKDIR /app

COPY test/ test/

CMD ["pytest",  "--config-file", "test/pytest.ini", "--cov", "scigateway_auth", "--cov-report", "term-missing", "-v"]


FROM python:3.13-alpine3.24@sha256:bf12ecc0bea3f171d55145dd02c78b5eeb09f30ee2ac9cc2b4c9e4e8f5e30741 AS prod

WORKDIR /app

RUN --mount=type=cache,target=/root/.cache \
    set -eux; \
    addgroup -g 500 -S scigateway-auth; \
    adduser -S -D -G scigateway-auth -H -u 500 -h /app scigateway-auth;

COPY --from=base /app /app
ENV PATH="/app/.venv/bin:$PATH"
USER scigateway-auth

CMD ["fastapi", "run", "scigateway_auth/main.py", "--host", "0.0.0.0", "--port", "8000"]

EXPOSE 8000
