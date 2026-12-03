FROM python:3.13-alpine
WORKDIR /app
COPY --chmod=644 server.py parcours.json ./
COPY --chmod=755 dossiers/ ./dossiers/
USER 65534:65534
CMD ["python", "-u", "server.py"]
