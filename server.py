import hashlib
import hmac
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import re
from urllib.parse import urlsplit

ROOT = Path(__file__).parent
PARCOURS = json.loads((ROOT / "parcours.json").read_text(encoding="utf-8"))
MAX_ANSWER_BYTES = 512


class ChallengeHandler(BaseHTTPRequestHandler):
    def respond(self, status, message, content_type="text/plain; charset=utf-8"):
        payload = message.encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def do_GET(self):
        path = urlsplit(self.path).path
        if path == "/":
            self.respond(HTTPStatus.OK, (
                "CTF Active Directory : Qui a obtenu les droits ?\n"
                "Une alerte signale un changement de droits dans le domaine Aurore.\n"
                "Le service contient les pièces fictives de l'enquête.\n\n"
                "Consulte le premier dossier avec GET /dossiers/depart/\n"
                "Chaque dossier indique les pièces, le format de réponse et l'URL de validation.\n"
            ))
            return

        match = re.fullmatch(r"/dossiers/([a-z0-9-]+)/([a-z0-9.-]*)", path)
        if not match or match[1] not in PARCOURS:
            self.respond(HTTPStatus.NOT_FOUND, "Pièce introuvable.\n")
            return

        filename = match[2] or "mission.txt"
        if filename in {".", ".."}:
            self.respond(HTTPStatus.NOT_FOUND, "Pièce introuvable.\n")
            return
        artifact = ROOT / "dossiers" / match[1] / filename
        if not artifact.is_file():
            self.respond(HTTPStatus.NOT_FOUND, "Pièce introuvable.\n")
            return

        content_type = "application/json" if filename.endswith(".json") else "text/plain; charset=utf-8"
        self.respond(HTTPStatus.OK, artifact.read_text(encoding="utf-8"), content_type)

    def do_POST(self):
        match = re.fullmatch(r"/validation/([a-z0-9-]+)", urlsplit(self.path).path)
        if not match or match[1] not in PARCOURS:
            self.respond(HTTPStatus.NOT_FOUND, "Épreuve introuvable.\n")
            return

        length = self.headers.get("Content-Length", "")
        if not length.isascii() or not length.isdecimal() or len(length) > 3:
            self.respond(HTTPStatus.BAD_REQUEST, "Envoie une réponse en texte brut.\n")
            return
        if not 0 < int(length) <= MAX_ANSWER_BYTES:
            self.respond(HTTPStatus.BAD_REQUEST, "La réponse doit contenir de 1 à 512 octets.\n")
            return
        try:
            answer = self.rfile.read(int(length)).decode("utf-8").strip().casefold()
        except UnicodeDecodeError:
            self.respond(HTTPStatus.BAD_REQUEST, "La réponse doit être en UTF-8.\n")
            return

        stage = PARCOURS[match[1]]
        digest = hashlib.sha256(answer.encode("utf-8")).hexdigest()
        if not hmac.compare_digest(digest, stage["sha256"]):
            self.respond(HTTPStatus.UNPROCESSABLE_ENTITY, "Réponse incorrecte. Vérifie le format et les pièces.\n")
            return

        lines = [f"FLAG{{{stage['flag']}}}"]
        lines.extend(f"Dossier suivant : /dossiers/{slug}/" for slug in stage["next"])
        if not stage["next"]:
            lines.append("Épreuve terminée.")
        self.respond(HTTPStatus.OK, "\n".join(lines) + "\n")


if __name__ == "__main__":
    with ThreadingHTTPServer(("0.0.0.0", 8080), ChallengeHandler) as server:
        server.serve_forever()
