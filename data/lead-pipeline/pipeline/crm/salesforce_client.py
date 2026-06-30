"""Salesforce CRM client using simple-salesforce."""

from __future__ import annotations

import logging
import os
from typing import Optional

from pipeline.models import NormalisedLead
from pipeline.crm.base import BaseCRMClient, register_crm

logger = logging.getLogger(__name__)


@register_crm("salesforce")
class SalesforceClient(BaseCRMClient):
    """Salesforce CRM integration via simple-salesforce."""

    def __init__(self, config):
        self.config = config
        self._sf = None

    def _resolve_credentials(self) -> tuple[str, str, str]:
        username = os.environ.get(self.config.username_env)
        password = os.environ.get(self.config.password_env)
        token = os.environ.get(self.config.token_env)

        if not all([username, password, token]):
            raise ValueError(
                f"Salesforce credentials incomplete. Set {self.config.username_env}, "
                f"{self.config.password_env}, and {self.config.token_env}."
            )
        return username, password, token

    async def connect(self) -> None:
        from simple_salesforce import Salesforce

        username, password, token = self._resolve_credentials()
        self._sf = Salesforce(
            username=username,
            password=password,
            security_token=token,
        )
        logger.info("Connected to Salesforce CRM")

    async def upsert_lead(self, lead: NormalisedLead) -> dict:
        if self._sf is None:
            raise RuntimeError("Salesforce client not connected. Call connect() first.")

        try:
            # Build the Lead object
            lead_data = {
                "FirstName": lead.first_name,
                "LastName": lead.last_name,
                "Email": lead.email,
                "Company": lead.company_name,
                "Title": lead.job_title,
                "Phone": lead.phone or "",
                "Website": lead.company_domain,
            }

            # Try to find existing lead by email
            existing = await self.find_by_email(lead.email)
            if existing:
                # Update
                result = self._sf.Lead.update(existing["id"], lead_data)
                logger.info("Salesforce update OK: %s -> lead %s", lead.email, existing["id"])
                return {"status": "updated", "id": existing["id"], "email": lead.email}
            else:
                # Create
                result = self._sf.Lead.create(lead_data)
                logger.info("Salesforce create OK: %s -> lead %s", lead.email, result["id"])
                return {"status": "created", "id": result["id"], "email": lead.email}

        except Exception as e:
            logger.error("Salesforce upsert failed for %s: %s", lead.email, e)
            raise

    async def find_by_email(self, email: str) -> Optional[dict]:
        if self._sf is None:
            raise RuntimeError("Salesforce client not connected. Call connect() first.")

        try:
            query = f"SELECT Id, Email FROM Lead WHERE Email = '{email}' LIMIT 1"
            result = self._sf.query(query)
            records = result.get("records", [])
            if records:
                return {"id": records[0]["Id"], "email": email}
        except Exception as e:
            logger.debug("Salesforce lookup error for %s: %s", email, e)
        return None

    async def close(self) -> None:
        self._sf = None
        logger.info("Salesforce client closed")