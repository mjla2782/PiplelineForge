"""Data models for the lead pipeline."""

from __future__ import annotations

from dataclasses import dataclass, field
from enum import Enum
from typing import Optional


class LeadStatus(Enum):
    """Status of a lead through the pipeline lifecycle."""

    SCRAPED = "scraped"
    CLEANED = "cleaned"
    DEDUP_NEW = "dedup_new"
    DEDUP_DUPLICATE = "dedup_duplicate"
    DEDUP_FLAGGED = "dedup_flagged"
    ENRICHED = "enriched"
    CRM_IMPORTED = "crm_imported"
    ERROR = "error"


@dataclass
class RawLead:
    """A lead as extracted directly from a source page."""

    source_id: str
    source_url: str
    name: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    company_name: Optional[str] = None
    company_website: Optional[str] = None
    job_title: Optional[str] = None
    location: Optional[str] = None
    social_urls: list[str] = field(default_factory=list)
    raw_data: dict = field(default_factory=dict)
    scraped_at: Optional[str] = None


@dataclass
class NormalisedLead:
    """A lead after cleaning and normalisation transforms."""

    source_id: str
    source_url: str
    name: str
    first_name: str
    last_name: str
    email: str
    email_domain: str
    company_name: str
    company_domain: str
    job_title: str
    job_title_normalised: str
    phone: Optional[str] = None
    phone_hash: Optional[str] = None
    location: Optional[str] = None
    social_urls: list[str] = field(default_factory=list)
    original_fields: dict = field(default_factory=dict)


@dataclass
class LeadFingerprint:
    """Deduplication fingerprint for a lead."""

    lead_id: str
    email_hash: Optional[str] = None
    phone_hash: Optional[str] = None
    domain_hash: Optional[str] = None
    name_bigram: Optional[str] = None


@dataclass
class PipelineRun:
    """Record of a single pipeline run execution."""

    run_id: str
    source_id: str
    status: str  # started, scraping, cleaning, deduping, enriching, completed, failed
    leads_scraped: int = 0
    leads_cleaned: int = 0
    leads_deduped_removed: int = 0
    leads_deduped_flagged: int = 0
    leads_enriched: int = 0
    leads_crm_upserted: int = 0
    errors_count: int = 0
    started_at: Optional[str] = None
    completed_at: Optional[str] = None
    error_message: Optional[str] = None


@dataclass
class PipelineError:
    """Record of an error during pipeline execution."""

    run_id: str
    phase: str  # scrape, clean, dedup, enrich, crm_import
    source: str
    error_class: str
    error_message: str
    traceback: str
    timestamp: str