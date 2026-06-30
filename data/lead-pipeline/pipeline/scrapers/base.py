"""Base scraper abstract class and registry."""

from __future__ import annotations

from abc import ABC, abstractmethod
from typing import Optional

from pipeline.models import RawLead
from pipeline.config import SourceConfig


class BaseScraper(ABC):
    """Abstract base for all source scrapers.

    Each scraper implements a three-phase pattern:
    1. Discovery — navigate to source, find lead listing pages
    2. Extraction — parse each lead card/row using CSS selectors
    3. Pagination — follow next-page links until exhaustion or limit
    """

    def __init__(self, config: SourceConfig):
        self.config = config
        self._stats = {"pages_scraped": 0, "leads_found": 0}

    @abstractmethod
    async def scrape(self) -> list[RawLead]:
        """Scrape leads from the configured source.

        Returns:
            A list of RawLead objects extracted from the source.
        """
        ...

    @abstractmethod
    async def close(self) -> None:
        """Release any resources held by the scraper (browser, sessions, etc.)."""
        ...

    @property
    def source_id(self) -> str:
        return self.config.id

    @property
    def stats(self) -> dict:
        return dict(self._stats)

    def validate_extracted_lead(self, lead: RawLead) -> bool:
        """Ensure a scraped lead has at least one identifying field."""
        return bool(lead.name or lead.email or lead.phone or lead.company_name)


# Simple scraper registry for factory-style instantiation
SCRAPER_REGISTRY: dict[str, type[BaseScraper]] = {}


def register_scraper(name: str):
    """Decorator to register a scraper class by type name."""

    def wrapper(cls: type[BaseScraper]) -> type[BaseScraper]:
        SCRAPER_REGISTRY[name] = cls
        return cls

    return wrapper


def get_scraper(config: SourceConfig) -> BaseScraper:
    """Factory: return the right scraper for a given source config."""
    if config.type in SCRAPER_REGISTRY:
        return SCRAPER_REGISTRY[config.type](config)

    # Fallback: try Playwright first, then BS4
    if config.type == "playwright":
        from pipeline.scrapers.playwright_scraper import PlaywrightScraper

        return PlaywrightScraper(config)
    elif config.type == "bs4":
        from pipeline.scrapers.bs4_scraper import BS4Scraper

        return BS4Scraper(config)

    raise ValueError(f"Unknown scraper type: {config.type}")