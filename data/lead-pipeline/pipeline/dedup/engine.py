"""Deduplication engine using fuzzy matching with blocking keys."""

from __future__ import annotations

import logging
from typing import Optional

from pipeline.models import NormalisedLead, LeadFingerprint

logger = logging.getLogger(__name__)


class DedupEngine:
    """Probabilistic deduplication using fuzzy matching and blocking.

    Strategy:
    1. Build blocking keys for the incoming lead
    2. Look up existing fingerprints in each blocking bucket
    3. Exact match on email/phone → reject (duplicate)
    4. Fuzzy match on company name + contact name → score and decide
    """

    def __init__(self, threshold_high: float = 92.0, threshold_medium: float = 75.0):
        self.threshold_high = threshold_high
        self.threshold_medium = threshold_medium
        self._fingerprints: dict[str, list[LeadFingerprint]] = {}
        self._known_emails: set[str] = set()
        self._known_phones: set[str] = set()

    def load_existing(self, fingerprints: list[LeadFingerprint]) -> None:
        """Load existing fingerprints into the engine for comparison."""
        for fp in fingerprints:
            # Index by blocking key
            if fp.email_hash:
                self._known_emails.add(fp.email_hash)
            if fp.phone_hash:
                self._known_phones.add(fp.phone_hash)

            for key_name in ["email_hash", "phone_hash", "domain_hash", "name_bigram"]:
                value = getattr(fp, key_name, None)
                if value:
                    self._fingerprints.setdefault(f"{key_name}:{value}", []).append(fp)

    def classify(self, lead: NormalisedLead, fingerprints: dict) -> str:
        """Classify a lead as 'new', 'duplicate', or 'flagged'.

        Args:
            lead: The normalised lead to check
            fingerprints: Dict of {email_hash/phone_hash -> existing record}

        Returns:
            One of: 'new', 'duplicate', 'flagged'
        """
        from pipeline.cleaners.transforms import sha256_hash

        # 1. Exact email match → duplicate
        if lead.email:
            email_hash = sha256_hash(lead.email)
            if email_hash in self._known_emails:
                logger.info("Exact email duplicate: %s", lead.email)
                return "duplicate"

        # 2. Exact phone match → duplicate
        if lead.phone:
            import re
            phone_digits = re.sub(r"\D", "", lead.phone)
            if phone_digits:
                phone_hash = sha256_hash(phone_digits)
                if phone_hash in self._known_phones:
                    logger.info("Exact phone duplicate: %s", lead.phone)
                    return "duplicate"

        # 3. Fuzzy match within domain bucket
        if lead.company_domain:
            domain_hash = sha256_hash(lead.company_domain)
            bucket_key = f"domain_hash:{domain_hash}"
            candidates = self._fingerprints.get(bucket_key, [])

            if candidates and lead.company_name and lead.name:
                from rapidfuzz import fuzz

                best_score = 0.0
                for existing in candidates:
                    # In production, resolve fingerprints to full leads for comparison
                    # For now, use name_bigram as a proxy
                    score = fuzz.token_sort_ratio(
                        f"{lead.company_name} {lead.name}".lower(),
                        f"{existing.lead_id} {existing.name_bigram or ''}".lower(),
                    )
                    best_score = max(best_score, score)

                if best_score >= self.threshold_high:
                    logger.info(
                        "High-confidence fuzzy duplicate: %s (score=%.1f)",
                        lead.email,
                        best_score,
                    )
                    return "duplicate"
                elif best_score >= self.threshold_medium:
                    logger.info(
                        "Medium-confidence fuzzy match: %s (score=%.1f)",
                        lead.email,
                        best_score,
                    )
                    return "flagged"

        return "new"

    def add_fingerprint(self, lead: NormalisedLead) -> LeadFingerprint:
        """Generate and store a fingerprint for a new lead."""
        from pipeline.cleaners.transforms import sha256_hash
        from pipeline.dedup.blocking import (
            email_blocking_key,
            phone_blocking_key,
            domain_blocking_key,
            name_bigram_blocking_key,
        )

        fp = LeadFingerprint(
            lead_id=lead.email,  # Use email as lead_id for now
            email_hash=email_blocking_key(lead.email),
            phone_hash=phone_blocking_key(lead.phone),
            domain_hash=domain_blocking_key(lead.email or lead.company_domain),
            name_bigram=name_bigram_blocking_key(lead.last_name, lead.company_name),
        )

        # Add to in-memory index
        if fp.email_hash:
            self._known_emails.add(fp.email_hash)
        if fp.phone_hash:
            self._known_phones.add(fp.phone_hash)
        for key_name in ["email_hash", "phone_hash", "domain_hash", "name_bigram"]:
            value = getattr(fp, key_name, None)
            if value:
                self._fingerprints.setdefault(f"{key_name}:{value}", []).append(fp)

        return fp