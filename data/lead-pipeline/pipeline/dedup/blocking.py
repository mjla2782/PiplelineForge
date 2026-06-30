"""Blocking key generators for deduplication."""

from __future__ import annotations

import hashlib
from typing import Optional

from pipeline.cleaners.transforms import extract_domain


def email_blocking_key(email: Optional[str]) -> Optional[str]:
    """SHA-256 hash of lowercased email for exact blocking."""
    if not email:
        return None
    cleaned = email.strip().lower()
    return hashlib.sha256(cleaned.encode("utf-8")).hexdigest()


def phone_blocking_key(phone: Optional[str]) -> Optional[str]:
    """SHA-256 hash of digits-only phone for exact blocking."""
    if not phone:
        return None
    import re

    digits = re.sub(r"\D", "", phone)
    if not digits:
        return None
    return hashlib.sha256(digits.encode("utf-8")).hexdigest()


def domain_blocking_key(email_or_url: Optional[str]) -> Optional[str]:
    """Domain extracted and hashed for organisation-level blocking."""
    domain = extract_domain(email_or_url)
    if not domain:
        return None
    return hashlib.sha256(domain.encode("utf-8")).hexdigest()


def name_bigram_blocking_key(
    surname: Optional[str], company: Optional[str]
) -> Optional[str]:
    """First 2 chars of surname + first 2 chars of company for broad blocking."""
    s = (surname or "").strip().lower()[:2]
    c = (company or "").strip().lower()[:2]
    if s and c:
        return f"{s}|{c}"
    return None