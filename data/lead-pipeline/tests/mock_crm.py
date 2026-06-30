"""Mock CRM client for testing — records upserts in memory."""

from __future__ import annotations

import logging
from typing import Optional

from pipeline.models import NormalisedLead
from pipeline.crm.base import BaseCRMClient, register_crm

logger = logging.getLogger(__name__)


@register_crm("mock")
class MockCRMClient(BaseCRMClient):
    """A CRM client that stores upserted leads in memory.

    Useful for testing pipeline lifecycle without real API calls.
    Records all upserts, duplicates, and errors for test assertions.
    """

    def __init__(self, config=None):
        self._connected = False
        self.upserted: list[dict] = []
        self.errors: list[tuple[str, Exception]] = []
        self._store: dict[str, dict] = {}

    async def connect(self) -> None:
        self._connected = True
        logger.info("Mock CRM connected")

    async def upsert_lead(self, lead: NormalisedLead) -> dict:
        if not self._connected:
            raise RuntimeError("Not connected")

        record = {
            "email": lead.email,
            "first_name": lead.first_name,
            "last_name": lead.last_name,
            "company_name": lead.company_name,
            "job_title": lead.job_title,
        }
        self.upserted.append(record)
        self._store[lead.email] = record
        logger.debug("Mock CRM upserted: %s", lead.email)
        return {"status": "upserted", "id": f"mock-{lead.email}", "email": lead.email}

    async def find_by_email(self, email: str) -> Optional[dict]:
        if email in self._store:
            return {"id": f"mock-{email}", "email": email}
        return None

    async def close(self) -> None:
        self._connected = False
        logger.info("Mock CRM disconnected")