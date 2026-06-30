"""Tests for the deduplication engine."""

import pytest
from pipeline.dedup.blocking import (
    email_blocking_key,
    phone_blocking_key,
    domain_blocking_key,
    name_bigram_blocking_key,
)
from pipeline.dedup.engine import DedupEngine
from pipeline.models import LeadFingerprint, NormalisedLead


class TestBlockingKeys:
    def test_email_key_consistent(self):
        assert email_blocking_key("John@Example.COM") == email_blocking_key("john@example.com")

    def test_email_key_none(self):
        assert email_blocking_key(None) is None

    def test_phone_key_digits_only(self):
        assert phone_blocking_key("(555) 123-4567") == phone_blocking_key("5551234567")

    def test_domain_key_from_email(self):
        k = domain_blocking_key("user@example.com")
        assert k is not None
        assert len(k) == 64

    def test_name_bigram(self):
        k = name_bigram_blocking_key("Smith", "Acme Corp")
        assert k == "sm|ac"


class TestDedupEngine:
    def test_exact_email_duplicate(self):
        engine = DedupEngine()
        fp = LeadFingerprint(
            lead_id="existing@test.com",
            email_hash=email_blocking_key("existing@test.com"),
        )
        engine.load_existing([fp])

        lead = NormalisedLead(
            source_id="src1",
            source_url="https://example.com",
            name="Test User",
            first_name="Test",
            last_name="User",
            email="existing@test.com",
            email_domain="test.com",
            company_name="Test Corp",
            company_domain="test.com",
            job_title="Engineer",
            job_title_normalised="Engineer",
        )

        assert engine.classify(lead, {}) == "duplicate"

    def test_new_lead(self):
        engine = DedupEngine()
        lead = NormalisedLead(
            source_id="src1",
            source_url="https://example.com",
            name="New User",
            first_name="New",
            last_name="User",
            email="new@example.com",
            email_domain="example.com",
            company_name="New Corp",
            company_domain="example.com",
            job_title="Engineer",
            job_title_normalised="Engineer",
        )

        assert engine.classify(lead, {}) == "new"

    def test_add_fingerprint(self):
        engine = DedupEngine()
        lead = NormalisedLead(
            source_id="src1",
            source_url="https://example.com",
            name="Test User",
            first_name="Test",
            last_name="User",
            email="test@test.com",
            email_domain="test.com",
            company_name="Test Corp",
            company_domain="test.com",
            job_title="Engineer",
            job_title_normalised="Engineer",
        )

        fp = engine.add_fingerprint(lead)
        assert fp.email_hash is not None
        assert fp.lead_id == "test@test.com"