"""Health check HTTP server for pipeline monitoring."""

from __future__ import annotations

import json
import logging
import time
from typing import Optional

logger = logging.getLogger(__name__)


class HealthServer:
    """Simple health check HTTP server using only stdlib.

    Exposes /health and /metrics endpoints on a configurable port.
    Designed to be run in a background thread.
    """

    def __init__(self, port: int = 9100):
        self.port = port
        self.start_time = time.time()
        self.last_run_time: Optional[str] = None
        self.last_run_status: Optional[str] = None
        self.metrics: dict[str, int | float] = {}
        self._server = None

    def update_run_status(self, status: str, timestamp: str) -> None:
        self.last_run_status = status
        self.last_run_time = timestamp

    def increment_metric(self, name: str, value: int = 1) -> None:
        self.metrics[name] = self.metrics.get(name, 0) + value

    def set_metric(self, name: str, value: int | float) -> None:
        self.metrics[name] = value

    def _build_health_response(self) -> bytes:
        uptime = time.time() - self.start_time
        body = {
            "status": "ok" if self.last_run_status != "failed" else "degraded",
            "uptime_seconds": round(uptime, 1),
            "last_run": {
                "time": self.last_run_time,
                "status": self.last_run_status,
            },
        }
        return json.dumps(body).encode("utf-8")

    def _build_metrics_response(self) -> bytes:
        lines = [
            "# HELP pipeline_leads_scraped_total Total leads scraped",
            "# TYPE pipeline_leads_scraped_total counter",
        ]
        for name, value in self.metrics.items():
            prom_name = name.replace(" ", "_").lower()
            lines.append(f"pipeline_{prom_name} {value}")
        lines.append("")
        return "\n".join(lines).encode("utf-8")

    def serve(self) -> None:
        """Run the health server (blocking). Use with threading."""
        import socket

        server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        server.bind(("127.0.0.1", self.port))
        server.listen(5)
        server.settimeout(1.0)
        self._server = server

        logger.info("Health server listening on 127.0.0.1:%d", self.port)

        while True:
            try:
                client, addr = server.accept()
                request = client.recv(1024).decode("utf-8")

                if "GET /health" in request:
                    response_body = self._build_health_response()
                    response = (
                        "HTTP/1.1 200 OK\r\n"
                        "Content-Type: application/json\r\n"
                        f"Content-Length: {len(response_body)}\r\n"
                        "Connection: close\r\n\r\n"
                    ).encode("utf-8") + response_body
                elif "GET /metrics" in request:
                    response_body = self._build_metrics_response()
                    response = (
                        "HTTP/1.1 200 OK\r\n"
                        "Content-Type: text/plain; version=0.0.4\r\n"
                        f"Content-Length: {len(response_body)}\r\n"
                        "Connection: close\r\n\r\n"
                    ).encode("utf-8") + response_body
                else:
                    response = (
                        "HTTP/1.1 404 Not Found\r\n"
                        "Content-Length: 0\r\n"
                        "Connection: close\r\n\r\n"
                    ).encode("utf-8")

                client.sendall(response)
                client.close()
            except socket.timeout:
                continue
            except Exception as e:
                logger.error("Health server error: %s", e)

    def stop(self) -> None:
        if self._server:
            self._server.close()
            self._server = None
            logger.info("Health server stopped")