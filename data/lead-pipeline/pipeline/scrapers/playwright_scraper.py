"""Playwright-based scraper for JavaScript-rendered sites."""

from __future__ import annotations

import logging
import random
from typing import Optional

from pipeline.models import RawLead
from pipeline.scrapers.base import BaseScraper, register_scraper

logger = logging.getLogger(__name__)

# Rotating pool of realistic User-Agent strings
USER_AGENTS = [
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36",
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36",
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36",
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:126.0) Gecko/20100101 Firefox/126.0",
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10.15; rv:126.0) Gecko/20100101 Firefox/126.0",
]


@register_scraper("playwright")
class PlaywrightScraper(BaseScraper):
    """Scraper using Playwright for JS-heavy, SPA, or login-walled sites."""

    def __init__(self, config):
        super().__init__(config)
        self._browser = None
        self._context = None
        self._page = None

    async def _ensure_browser(self):
        """Lazy-init a Playwright browser instance."""
        if self._browser is not None:
            return

        from playwright.async_api import async_playwright

        self._playwright = await async_playwright().start()
        self._browser = await self._playwright.chromium.launch(
            headless=True,
            args=[
                "--no-sandbox",
                "--disable-setuid-sandbox",
                "--disable-dev-shm-usage",
                "--disable-gpu",
            ],
        )
        user_agent = random.choice(USER_AGENTS)
        self._context = await self._browser.new_context(
            user_agent=user_agent,
            viewport={"width": 1280, "height": 800},
            extra_http_headers={
                "Accept-Language": "en-US,en;q=0.9",
                "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
            },
        )
        self._page = await self._context.new_page()

    async def scrape(self) -> list[RawLead]:
        """Navigate source URL, extract leads, and paginate."""
        await self._ensure_browser()
        all_leads: list[RawLead] = []
        sel = self.config.selectors
        pagination = self.config.pagination
        throttle = self.config.throttle

        page = self._page
        current_url = self.config.url

        for page_num in range(1, pagination.max_pages + 1):
            logger.info("Scraping page %d: %s", page_num, current_url)

            try:
                await page.goto(current_url, wait_until="networkidle", timeout=30000)
                await page.wait_for_selector(sel.lead_container, timeout=10000)
            except Exception as e:
                logger.warning("Failed to load page %d: %s", page_num, e)
                break

            # Extract leads from the current page
            lead_elements = await page.query_selector_all(sel.lead_container)
            logger.info("Found %d lead elements on page %d", len(lead_elements), page_num)

            for elem in lead_elements:
                lead = await self._extract_lead(elem, current_url)
                if lead and self.validate_extracted_lead(lead):
                    all_leads.append(lead)

            self._stats["leads_found"] += len(lead_elements)
            self._stats["pages_scraped"] = page_num

            # Handle pagination
            if pagination.type == "none":
                break
            elif pagination.type == "next_button" and pagination.selector:
                next_button = await page.query_selector(pagination.selector)
                if next_button:
                    is_disabled = await next_button.get_attribute("disabled")
                    if is_disabled:
                        break
                    current_url = await next_button.get_attribute("href")
                    if current_url and not current_url.startswith("http"):
                        from urllib.parse import urljoin

                        current_url = urljoin(self.config.url, current_url)
                    # Respect throttle delay
                    import asyncio

                    delay = throttle.min_delay + random.uniform(0, 1)
                    await asyncio.sleep(delay)
                else:
                    break
            elif pagination.type == "url_param" and pagination.url_param:
                from urllib.parse import urlencode, urlparse, parse_qs, urlunparse

                parsed = urlparse(self.config.url)
                qs = parse_qs(parsed.query)
                qs[pagination.url_param] = [str(page_num + 1)]
                parsed = parsed._replace(query=urlencode(qs, doseq=True))
                current_url = urlunparse(parsed)
            else:
                break

        return all_leads

    async def _extract_lead(
        self, element, page_url: str
    ) -> Optional[RawLead]:
        """Extract a single lead from a DOM element using configured selectors."""
        sel = self.config.selectors

        try:
            name = await self._get_text(element, sel.name) if sel.name else None
            email = await self._get_text(element, sel.email) if sel.email else None
            phone = await self._get_text(element, sel.phone) if sel.phone else None
            company_name = await self._get_text(element, sel.company_name) if sel.company_name else None
            company_website = await self._get_attribute(element, sel.company_website, "href") if sel.company_website else None
            job_title = await self._get_text(element, sel.job_title) if sel.job_title else None
            location = await self._get_text(element, sel.location) if sel.location else None
        except Exception as e:
            logger.debug("Error extracting lead element: %s", e)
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

    async def _get_text(self, element, selector: str) -> Optional[str]:
        """Get inner text of a child element by selector."""
        try:
            child = await element.query_selector(selector)
            if child:
                text = await child.inner_text()
                return text.strip() if text else None
        except Exception:
            pass
        return None

    async def _get_attribute(self, element, selector: str, attr: str) -> Optional[str]:
        """Get an attribute of a child element by selector."""
        try:
            child = await element.query_selector(selector)
            if child:
                return await child.get_attribute(attr)
        except Exception:
            pass
        return None

    async def close(self) -> None:
        """Release browser resources."""
        if self._page:
            await self._page.close()
        if self._context:
            await self._context.close()
        if self._browser:
            await self._browser.close()
        if hasattr(self, "_playwright"):
            await self._playwright.stop()
        logger.info("Playwright scraper resources released")