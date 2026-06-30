"""Tests for data cleaning and normalisation transforms."""

import pytest
from pipeline.cleaners.transforms import (
    normalise_email,
    normalise_phone,
    normalise_company_name,
    normalise_job_title,
    normalise_url,
    extract_domain,
    split_name,
    sha256_hash,
)


class TestNormaliseEmail:
    def test_valid_email(self):
        assert normalise_email("  John@Example.COM ") == ("john@example.com", True)

    def test_invalid_email_no_at(self):
        assert normalise_email("notanemail") == (None, False)

    def test_invalid_email_no_domain(self):
        assert normalise_email("user@") == (None, False)

    def test_empty_email(self):
        assert normalise_email("") == (None, False)

    def test_none_email(self):
        assert normalise_email(None) == (None, False)


class TestNormalisePhone:
    def test_us_number_no_country(self):
        assert normalise_phone("(555) 123-4567") == ("+15551234567", True)

    def test_us_number_with_country(self):
        assert normalise_phone("+1 555-123-4567") == ("+15551234567", True)

    def test_empty_phone(self):
        assert normalise_phone("") == (None, False)

    def test_none_phone(self):
        assert normalise_phone(None) == (None, False)

    def test_international_number(self):
        result, valid = normalise_phone("+44 20 7946 0958")
        assert valid
        assert "+44" in result


class TestNormaliseCompanyName:
    def test_strip_inc(self):
        assert normalise_company_name("Acme Inc.") == ("Acme", True)

    def test_strip_llc(self):
        assert normalise_company_name("Tech Startup, LLC") == ("Tech Startup", True)

    def test_strip_ltd(self):
        assert normalise_company_name("Global Corp Ltd") == ("Global Corp", True)

    def test_plain_name(self):
        assert normalise_company_name("  Acme Corporation  ") == ("Acme Corporation", True)

    def test_empty(self):
        assert normalise_company_name("") == (None, False)


class TestNormaliseJobTitle:
    def test_vp_expansion(self):
        _, normalised = normalise_job_title("VP of Sales")
        assert "Vice President" in normalised

    def test_ceo_expansion(self):
        _, normalised = normalise_job_title("CEO")
        assert "Chief Executive Officer" == normalised

    def test_plain_title(self):
        original, normalised = normalise_job_title("Engineering Manager")
        assert normalised == "Engineering Manager"

    def test_empty_title(self):
        assert normalise_job_title("") == ("", "")


class TestNormaliseUrl:
    def test_add_https(self):
        assert normalise_url("example.com") == ("https://example.com", True)

    def test_preserve_https(self):
        assert normalise_url("https://example.com") == ("https://example.com", True)

    def test_strip_trailing_slash(self):
        assert normalise_url("https://example.com/") == ("https://example.com", True)

    def test_invalid_url(self):
        assert normalise_url("not a url") == (None, False)


class TestExtractDomain:
    def test_from_email(self):
        assert extract_domain("user@example.com") == "example.com"

    def test_from_url(self):
        assert extract_domain("https://www.example.com/page") == "example.com"

    def test_bare_domain(self):
        assert extract_domain("example.com") == "example.com"

    def test_none_input(self):
        assert extract_domain(None) is None


class TestSplitName:
    def test_full_name(self):
        assert split_name("John Smith") == ("John", "Smith")

    def test_single_name(self):
        assert split_name("John") == ("John", None)

    def test_empty(self):
        assert split_name("") == (None, None)


class TestSha256Hash:
    def test_consistent_hash(self):
        h1 = sha256_hash("hello")
        h2 = sha256_hash("hello")
        assert h1 == h2
        assert len(h1) == 64  # SHA-256 hex length