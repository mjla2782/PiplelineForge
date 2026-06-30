"""Data cleaning and normalisation transforms.

All transforms are idempotent and stateless — safe to retry.
Each function takes a value and returns (cleaned_value, is_valid).
"""

from __future__ import annotations

import hashlib
import logging
import re
from typing import Optional

logger = logging.getLogger(__name__)


def normalise_email(email: Optional[str]) -> tuple[Optional[str], bool]:
    """Strip whitespace, lowercase, validate format."""
    if not email or not email.strip():
        return None, False

    cleaned = email.strip().lower()

    # Basic RFC 5321 check via regex
    pattern = r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$"
    if not re.match(pattern, cleaned):
        logger.debug("Invalid email format: %s", cleaned)
        return None, False

    return cleaned, True


def normalise_phone(phone: Optional[str], default_country: str = "1") -> tuple[Optional[str], bool]:
    """Strip formatting, add country code if missing, validate length."""
    if not phone or not phone.strip():
        return None, False

    # Strip all non-digit characters
    digits = re.sub(r"\D", "", phone.strip())

    # Validate length: US/CA numbers are 10 digits, with country prefix it's 11
    if len(digits) == 10:
        return f"+{default_country}{digits}", True
    elif len(digits) == 11 and digits.startswith(default_country):
        return f"+{digits}", True
    elif len(digits) > 11:
        # Could be international — return as-is with + prefix
        return f"+{digits}", True

    logger.debug("Invalid phone number: %s (digits: %s)", phone, digits)
    return None, False


def normalise_company_name(name: Optional[str]) -> tuple[Optional[str], bool]:
    """Strip legal suffixes, title-case."""
    if not name or not name.strip():
        return None, False

    cleaned = name.strip()

    # Remove common legal suffixes (case-insensitive)
    # Only strips ONE suffix (the longest match) to avoid stripping
    # genuine company name words like "Corp" in "Global Corp".
    # Only includes suffixes that are clearly legal designators.
    suffixes = [
        r",?\s*Pty\s+Ltd\.?$",
        r",?\s*Inc\.?$",
        r",?\s*LLC\.?$",
        r",?\s*Ltd\.?$",
        r",?\s*Limited\.?$",
        r",?\s*GmbH\.?$",
        r",?\s*PLC\.?$",
        r",?\s*LLP\.?$",
        r",?\s*P\.?C\.?$",
    ]
    for suffix in suffixes:
        if re.search(suffix, cleaned, flags=re.IGNORECASE):
            cleaned = re.sub(suffix, "", cleaned, flags=re.IGNORECASE)
            break  # Only strip the first (longest-matching) suffix

    cleaned = cleaned.strip()
    if not cleaned:
        return None, False

    return cleaned, True


def normalise_job_title(title: Optional[str]) -> tuple[str, str]:
    """Return (original, normalised). Map common variations to standardised."""
    if not title or not title.strip():
        return "", ""

    original = title.strip()

    # Map common abbreviations to full forms
    mappings = {
        "vp": "Vice President",
        "v.p.": "Vice President",
        "ceo": "Chief Executive Officer",
        "c.e.o.": "Chief Executive Officer",
        "cto": "Chief Technology Officer",
        "c.t.o.": "Chief Technology Officer",
        "cfo": "Chief Financial Officer",
        "c.f.o.": "Chief Financial Officer",
        "coo": "Chief Operating Officer",
        "c.o.o.": "Chief Operating Officer",
        "cmo": "Chief Marketing Officer",
        "c.m.o.": "Chief Marketing Officer",
        "cio": "Chief Information Officer",
        "c.i.o.": "Chief Information Officer",
        "cpo": "Chief Product Officer",
        "c.r.o.": "Chief Revenue Officer",
        "cro": "Chief Revenue Officer",
        "sdr": "Sales Development Representative",
        "bdr": "Business Development Representative",
        "ae": "Account Executive",
        "am": "Account Manager",
        "csm": "Customer Success Manager",
        "swe": "Software Engineer",
        "pm": "Product Manager",
        "hr": "Human Resources",
        "eng": "Engineer",
        "dir": "Director",
        "sr.": "Senior",
        "jr.": "Junior",
    }

    normalised = original.strip().rstrip(".")

    # Check against abbreviation mappings using lowercased version
    normalised_lower = original.lower().strip().rstrip(".")
    for abbr, full in mappings.items():
        if normalised_lower == abbr or normalised_lower.startswith(abbr + " "):
            # Preserve case of the original after the abbreviation
            rest = original[len(abbr):] if original.lower().startswith(abbr) else ""
            normalised = full + rest
            break

    return original, normalised


def normalise_url(url: Optional[str]) -> tuple[Optional[str], bool]:
    """Ensure https:// prefix, strip trailing slash, basic format check."""
    if not url or not url.strip():
        return None, False

    cleaned = url.strip()

    # Strip trailing slash
    cleaned = cleaned.rstrip("/")

    # Add https:// if no protocol
    if not cleaned.startswith(("http://", "https://")):
        cleaned = "https://" + cleaned

    # Basic URL pattern check
    pattern = r"^https?://[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}"
    if not re.match(pattern, cleaned):
        logger.debug("Invalid URL format: %s", cleaned)
        return None, False

    return cleaned, True


def extract_domain(email_or_url: Optional[str]) -> Optional[str]:
    """Extract domain from email address or URL."""
    if not email_or_url:
        return None

    email_or_url = email_or_url.strip().lower()

    # Try email pattern first
    email_match = re.match(r"^[^@]+@(.+)$", email_or_url)
    if email_match:
        return email_match.group(1)

    # Try URL pattern
    url_match = re.match(r"https?://(?:www\.)?([^/]+)", email_or_url)
    if url_match:
        return url_match.group(1)

    # Bare domain
    domain_match = re.match(r"^([a-zA-Z0-9.-]+\.[a-zA-Z]{2,})$", email_or_url)
    if domain_match:
        return domain_match.group(1)

    return None


def split_name(full_name: Optional[str]) -> tuple[Optional[str], Optional[str]]:
    """Split full name into first and last name."""
    if not full_name or not full_name.strip():
        return None, None

    parts = full_name.strip().split(None, 1)
    if len(parts) == 1:
        return parts[0], None
    return parts[0], parts[1]


def sha256_hash(value: str) -> str:
    """Return SHA-256 hex digest of a value."""
    return hashlib.sha256(value.encode("utf-8")).hexdigest()