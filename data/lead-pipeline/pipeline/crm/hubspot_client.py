"""HubSpot CRM client using the official Python SDK."""

from __future__ import annotations

import logging
import os
from typing import Optional

from pipeline.models import NormalisedLead
from pipeline.crm.base import BaseCRMClient, register_crm

logger = logging.getLogger(__name__)


@register_crm("hubspot")
class HubSpotClient(BaseCRMClient):
    """HubSpot CRM integration via hubspot-api-client."""

    def __init__(self, config):
        self.config = config
        self._client = None
        self._token: Optional[str] = None

    def _resolve_token(self) -> str:
        token = os.environ.get(self.config.api_token_env)
        if not token:
            raise ValueError(
                f"HubSpot API token not found. Set {self.config.api_token_env} env var."
            )
        return token

    async def connect(self) -> None:
        from hubspot import HubSpot

        self._token = self._resolve_token()
        self._client = HubSpot(access_token=self._token, retry=True)
        logger.info("Connected to HubSpot CRM")

    async def upsert_lead(self, lead: NormalisedLead) -> dict:
        if self._client is None:
            raise RuntimeError("HubSpot client not connected. Call connect() first.")

        try:
            # Build the contact properties payload
            properties = {
                "email": lead.email,
                "firstname": lead.first_name,
                "lastname": lead.last_name,
                "jobtitle": lead.job_title,
                "company": lead.company_name,
                "phone": lead.phone or "",
                "website": lead.company_domain,
            }

            # Use Simple Public Object API for upsert by email
            response = self._client.crm.contacts.basic_api.create_or_update(
                simple_public_object_input_for_create={"properties": properties},
                id_property="email",
            )

            record_id = response.id
            logger.info("HubSpot upsert OK: %s -> contact %s", lead.email, record_id)

            return {"status": "upserted", "id": record_id, "email": lead.email}

        except Exception as e:
            logger.error("HubSpot upsert failed for %s: %s", lead.email, e)
            raise

    async def find_by_email(self, email: str) -> Optional[dict]:
        if self._client is None:
            raise RuntimeError("HubSpot client not connected. Call connect() first.")

        try:
            response = self._client.crm.contacts.basic_api.get_by_id(
                contact_id=email,
                id_property="email",
            )
            return {"id": response.id, "email": email}
        except Exception:
            return None

    async def close(self) -> None:
        if self._client:
            self._client = None
        logger.info("HubSpot client closed")