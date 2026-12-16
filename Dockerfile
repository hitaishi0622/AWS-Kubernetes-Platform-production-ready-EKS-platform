FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080

WORKDIR /app

RUN groupadd --gid 10001 appgroup \
    && useradd --uid 10001 --gid appgroup --home-dir /app --no-create-home appuser

COPY --chown=appuser:appgroup app ./app

USER appuser

EXPOSE 8080

CMD ["python", "-m", "app.server"]
