"""Scheduling helpers — runs a full pipeline cycle for a single source."""

from __future__ import annotations

import asyncio
import json
import logging
import uuid
from datetime import datetime
from pathlib import Path

from pipeline.config import PipelineConfig, SourceConfig
from pipeline.models import NormalisedLead, PipelineRun, PipelineError
from pipeline.scrapers.base import get_scraper
from pipeline.cleaners import transforms as cleaners
from pipeline.dedup.engine import DedupEngine
from pipeline.dedup.blocking import (
    email_blocking_key,
    phone_blocking_key,
    domain_blocking_key,
    name_bigram_blocking_key,
)
from pipeline.crm.base import get_crm_client
from pipeline.monitor.metrics import MetricTracker

logger = logging.getLogger(__name__)


async def run_pipeline_for_source(
    source: SourceConfig,
    pipeline_cfg: PipelineConfig,
) -> dict:
    """Execute a full pipeline cycle: scrape → clean → dedup → enrich → CRM.

    Args:
        source: The source configuration to scrape.
        pipeline_cfg: Global pipeline settings.

    Returns:
        Summary dict of the run.
    """
    run_id = f"{pipeline_cfg.run_id_prefix}{uuid.uuid4().hex[:12]}"
    tracker = MetricTracker(run_id=run_id, source_id=source.id)

    logger.info("Pipeline run %s | Source: %s (%s)", run_id, source.name, source.id)

    # ---------- SCRAPE ----------
    with tracker.phase_timer("scrape"):
        scraper = get_scraper(source)
        try:
            raw_leads = await scraper.scrape()
            tracker.increment("leads_scraped", len(raw_leads))
            logger.info("Scraped %d raw leads from %s", len(raw_leads), source.name)

            # Save raw leads to JSONL for audit trail
            raw_dir = Path(pipeline_cfg.data_dir) / "raw" / source.id
            raw_dir.mkdir(parents=True, exist_ok=True)
            raw_path = raw_dir / f"{run_id}.jsonl"
            with open(raw_path, "w") as f:
                for lead in raw_leads:
                    f.write(json.dumps(lead.__dict__, default=str) + "\n")
        finally:
            await scraper.close()

    # ---------- CLEAN ----------
    with tracker.phase_timer("clean"):
        normalised_leads = []
        for raw in raw_leads:
            try:
                # Normalise all fields
                email, email_valid = cleaners.normalise_email(raw.email)
                phone, phone_valid = cleaners.normalise_phone(raw.phone)
                company_name, company_valid = cleaners.normalise_company_name(raw.company_name)
                url, url_valid = cleaners.normalise_url(raw.company_website)
                _orig, normalised_title = cleaners.normalise_job_title(raw.job_title)
                first, last = cleaners.split_name(raw.name)
                domain = cleaners.extract_domain(email or url)

                if not email_valid:
                    logger.debug("Skipping lead without valid email: %s", raw.name)
                    continue

                normalised = NormalisedLead(
                    source_id=raw.source_id,
                    source_url=raw.source_url,
                    name=raw.name or "",
                    first_name=first or "",
                    last_name=last or "",
                    email=email or "",
                    email_domain=domain or "",
                    phone=phone,
                    phone_hash=cleaners.sha256_hash(phone) if phone else None,
                    company_name=company_name or "",
                    company_domain=domain or "",
                    job_title=raw.job_title or "",
                    job_title_normalised=normalised_title,
                    location=raw.location,
                )
                normalised_leads.append(normalised)
            except Exception as e:
                logger.error("Clean error for lead %s: %s", raw.name, e)
                tracker.increment("clean_errors")

        tracker.increment("leads_cleaned", len(normalised_leads))
        logger.info("Cleaned %d leads (from %d raw)", len(normalised_leads), len(raw_leads))

    # ---------- DEDUP ----------
    with tracker.phase_timer("dedup"):
        dedup = DedupEngine(
            threshold_high=pipeline_cfg.dedup.fuzzy_threshold_high,
            threshold_medium=pipeline_cfg.dedup.fuzzy_threshold_medium,
        )

        # Load existing fingerprints from the database for cross-run dedup
        # (in a real run these would be loaded from the pipeline DB)
        # For now the engine starts with an empty fingerprint set

        new_leads = []
        dup_removed = 0
        dup_flagged = 0

        for lead in normalised_leads:
            classification = dedup.classify(lead, {})
            if classification == "duplicate":
                dup_removed += 1
            elif classification == "flagged":
                dup_flagged += 1
                new_leads.append(lead)
            else:
                new_leads.append(lead)

            # Add fingerprint regardless so future runs catch duplicates
            dedup.add_fingerprint(lead)

        tracker.set_metric("duplicates_removed", dup_removed)
        tracker.set_metric("duplicates_flagged", dup_flagged)
        logger.info(
            "Dedup: %d new, %d removed, %d flagged (of %d total)",
            len(new_leads),
            dup_removed,
            dup_flagged,
            len(normalised_leads),
        )

    # ---------- CRM ENRICH & IMPORT ----------
    if new_leads and pipeline_cfg.crm.primary:
        with tracker.phase_timer("crm"):
            crm = get_crm_client(pipeline_cfg.crm.primary, pipeline_cfg.crm.hubspot)
            try:
                await crm.connect()
                for lead in new_leads:
                    try:
                        result = await crm.upsert_lead(lead)
                        tracker.increment("crm_upserted")
                        logger.debug("CRM upsert OK: %s -> %s", lead.email, result.get("id"))
                    except Exception as e:
                        logger.error("CRM upsert failed for %s: %s", lead.email, e)
                        tracker.increment("crm_errors")
            finally:
                await crm.close()

    # ---------- SUMMARY ----------
    summary = tracker.log_summary()
    summary["run_id"] = run_id
    summary["source_id"] = source.id
    summary["status"] = "completed"

    logger.info(
        "Pipeline run %s complete: %d scraped, %d cleaned, %d new, %d CRM upserted",
        run_id,
        len(raw_leads),
        len(normalised_leads),
        len(new_leads),
        tracker.counters.get("crm_upserted", 0),
    )

    return summary