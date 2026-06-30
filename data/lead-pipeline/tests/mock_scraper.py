"""Mock scraper for testing — returns sample leads without network access."""

from __future__ import annotations

import logging
from typing import Optional

from pipeline.models import RawLead
from pipeline.scrapers.base import BaseScraper, register_scraper

logger = logging.getLogger(__name__)

SAMPLE_LEADS_1 = [
    RawLead(
        source_id="test_source",
        source_url="https://example.com/page1",
        name="Alice Johnson",
        email="alice@acmecorp.com",
        phone="+1-555-0101",
        company_name="Acme Corp",
        company_website="https://acmecorp.com",
        job_title="CEO",
        location="San Francisco, CA",
    ),
    RawLead(
        source_id="test_source",
        source_url="https://example.com/page1",
        name="Bob Smith",
        email="bob@acmecorp.com",
        phone="+1-555-0102",
        company_name="Acme Corp",
        company_website="https://acmecorp.com",
        job_title="CTO",
        location="San Francisco, CA",
    ),
    RawLead(
        source_id="test_source",
        source_url="https://example.com/page1",
        name="Carol Davis",
        email="carol@globex.io",
        phone="+1-555-0201",
        company_name="Globex Inc.",
        company_website="https://globex.io",
        job_title="VP of Sales",
        location="New York, NY",
    ),
    RawLead(
        source_id="test_source",
        source_url="https://example.com/page1",
        name="David Wilson",
        email="david@initech.com",
        phone="+1-555-0301",
        company_name="Initech LLC",
        job_title="SDR",
    ),
]

SAMPLE_LEADS_2 = [
    RawLead(
        source_id="test_source",
        source_url="https://example.com/page2",
        name="Eve Adams",
        email="eve@umbrella.org",
        phone="+1-555-0401",
        company_name="Umbrella Corp.",
        company_website="https://umbrella.org",
        job_title="CMO",
        location="Chicago, IL",
    ),
    # Duplicate of Alice with slightly different formatting
    RawLead(
        source_id="test_source",
        source_url="https://example.com/page2",
        name="Alice Johnson",
        email="alice@acmecorp.com",
        company_name="Acme Corp",
        job_title="CEO",
    ),
    # Lead with missing email (should be filtered out by cleaner)
    RawLead(
        source_id="test_source",
        source_url="https://example.com/page2",
        name="Frank Miller",
        email=None,
        company_name="Initech LLC",
        job_title="Engineer",
    ),
]


@register_scraper("mock")
class MockScraper(BaseScraper):
    """A scraper that returns predefined sample data.

    Useful for testing pipeline lifecycle without network access.
    First call returns SAMPLE_LEADS_1, second call returns SAMPLE_LEADS_2.
    """

    def __init__(self, config):
        super().__init__(config)
        self._call_count = 0

    async def scrape(self) -> list[RawLead]:
        self._call_count += 1
        if self._call_count == 1:
            leads = SAMPLE_LEADS_1
        else:
            leads = SAMPLE_LEADS_2
        logger.info("MockScraper returning %d leads (call #%d)", len(leads), self._call_count)
        self._stats["leads_found"] = len(leads)
        self._stats["pages_scraped"] = self._call_count
        return list(leads)

    async def close(self) -> None:
        logger.info("MockScraper closed")