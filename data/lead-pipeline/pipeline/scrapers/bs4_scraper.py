"""BeautifulSoup-based scraper for static HTML sites."""

from __future__ import annotations

import asyncio
import logging
import random
from typing import Optional
from urllib.parse import urljoin, urlparse

import httpx

from pipeline.models import RawLead
from pipeline.scrapers.base import BaseScraper, register_scraper

logger = logging.getLogger(__name__)

USER_AGENTS = [
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36",
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36",
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36",
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:126.0) Gecko/20100101 Firefox/126.0",
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10.15; rv:126.0) Gecko/20100101 Firefox/126.0",
]


@register_scraper("bs4")
class BS4Scraper(BaseScraper):
    """Scraper using BeautifulSoup for simple static HTML pages.

    Suitable for directory listings, sitemaps, and pages where content
    is rendered server-side without JavaScript.
    """

    def __init__(self, config):
        super().__init__(config)
        self._client: Optional[httpx.AsyncClient] = None

    async def _ensure_client(self) -> httpx.AsyncClient:
        if self._client is None:
            self._client = httpx.AsyncClient(
                headers={
                    "User-Agent": random.choice(USER_AGENTS),
                    "Accept": "text/html,application/xhtml+xml",
                    "Accept-Language": "en-US,en;q=0.9",
                },
                follow_redirects=True,
                timeout=30.0,
            )
        return self._client

    async def _fetch_page(self, url: str) -> Optional[str]:
        """Fetch page HTML, handling errors and rate limits."""
        client = await self._ensure_client()
        try:
            response = await client.get(url)
            if response.status_code == 429:
                retry_after = int(response.headers.get("Retry-After", "60"))
                logger.warning("Rate limited (429) on %s, backing off %ds", url, retry_after)
                await asyncio.sleep(retry_after)
                response = await client.get(url)
            response.raise_for_status()
            return response.text
        except httpx.HTTPStatusError as e:
            logger.error("HTTP error fetching %s: %d %s", url, e.response.status_code, e.response.reason_phrase)
            return None
        except httpx.RequestError as e:
            logger.error("Request error fetching %s: %s", url, e)
            return None

    async def scrape(self) -> list[RawLead]:
        """Fetch source pages and extract leads using BeautifulSoup."""
        from bs4 import BeautifulSoup

        all_leads: list[RawLead] = []
        sel = self.config.selectors
        pagination = self.config.pagination
        throttle = self.config.throttle

        current_url = self.config.url

        for page_num in range(1, pagination.max_pages + 1):
            logger.info("BS4 scraping page %d: %s", page_num, current_url)

            html = await self._fetch_page(current_url)
            if html is None:
                break

            soup = BeautifulSoup(html, "lxml")
            containers = soup.select(sel.lead_container)
            logger.info("Found %d lead containers on page %d", len(containers), page_num)

            for container in containers:
                lead = self._extract_lead(container, current_url)
                if lead and self.validate_extracted_lead(lead):
                    all_leads.append(lead)

            self._stats["leads_found"] += len(containers)
            self._stats["pages_scraped"] = page_num

            # Handle pagination
            if pagination.type == "none":
                break
            elif pagination.type == "next_button" and pagination.selector:
                next_el = soup.select_one(pagination.selector)
                if next_el:
                    href = next_el.get("href")
                    if href:
                        if next_el.get("disabled"):
                            break
                        current_url = urljoin(self.config.url, href)
                        delay = throttle.min_delay + random.uniform(0, 1)
                        await asyncio.sleep(delay)
                    else:
                        break
                else:
                    break
            elif pagination.type == "url_param" and pagination.url_param:
                from urllib.parse import urlencode, parse_qs, urlparse, urlunparse

                parsed = urlparse(self.config.url)
                qs = parse_qs(parsed.query)
                qs[pagination.url_param] = [str(page_num + 1)]
                parsed = parsed._replace(query=urlencode(qs, doseq=True))
                current_url = urlunparse(parsed)
            else:
                break

        return all_leads

    def _extract_lead(self, container, page_url: str) -> Optional[RawLead]:
        """Extract a single lead from a BeautifulSoup element."""
        sel = self.config.selectors

        try:
            name = self._get_text(container, sel.name) if sel.name else None
            email = self._get_text(container, sel.email) if sel.email else None
            phone = self._get_text(container, sel.phone) if sel.phone else None
            company_name = self._get_text(container, sel.company_name) if sel.company_name else None
            company_website = self._get_attribute(container, sel.company_website, "href") if sel.company_website else None
            job_title = self._get_text(container, sel.job_title) if sel.job_title else None
            location = self._get_text(container, sel.location) if sel.location else None
        except Exception as e:
            logger.debug("Error extracting BS4 lead: %s", e)
            return None

        return RawLead(
            source_id=self.config.id,
            source_url=page_url,
            name=name,
            email=email,
            phone=phone,
            company_name=company_name,
            company_website=company_website,
            job_title=job_title,
            location=location,
        )

    def _get_text(self, container, selector: str) -> Optional[str]:
        """Get text content of a CSS-selected child element."""
        el = container.select_one(selector)
        if el:
            text = el.get_text(strip=True)
            return text if text else None
        return None

    def _get_attribute(self, container, selector: str, attr: str) -> Optional[str]:
        """Get an attribute value from a CSS-selected child element."""
        el = container.select_one(selector)
        if el:
            val = el.get(attr)
            return val.strip() if val else None
        return None

    async def close(self) -> None:
        """Release the HTTP client."""
        if self._client:
            await self._client.aclose()
            self._client = None
        logger.info("BS4 scraper resources released")