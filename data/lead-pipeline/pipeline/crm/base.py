"""Base CRM client abstract class."""

from __future__ import annotations

from abc import ABC, abstractmethod
from typing import Optional

from pipeline.models import NormalisedLead


class BaseCRMClient(ABC):
    """Abstract base for CRM integrations.

    Each concrete client implements upsert operations for a specific CRM
    platform (HubSpot, Salesforce, etc.).
    """

    @abstractmethod
    async def connect(self) -> None:
        """Establish authenticated connection to the CRM API."""
        ...

    @abstractmethod
    async def upsert_lead(self, lead: NormalisedLead) -> dict:
        """Insert or update a lead/contact in the CRM.

        Uses email as the unique identifier for matching.

        Returns:
            CRM API response dict with status and record ID.
        """
        ...

    @abstractmethod
    async def find_by_email(self, email: str) -> Optional[dict]:
        """Look up an existing record by email address.

        Returns:
            Record dict if found, None otherwise.
        """
        ...

    @abstractmethod
    async def close(self) -> None:
        """Close the API client session."""
        ...


CRM_REGISTRY: dict[str, type[BaseCRMClient]] = {}


def register_crm(name: str):
    """Decorator to register a CRM client class."""

    def wrapper(cls: type[BaseCRMClient]) -> type[BaseCRMClient]:
        CRM_REGISTRY[name] = cls
        return cls

    return wrapper


def get_crm_client(name: str, config) -> BaseCRMClient:
    """Factory: return the right CRM client for a given name."""
    if name in CRM_REGISTRY:
        return CRM_REGISTRY[name](config)
    raise ValueError(f"Unknown CRM: {name}")