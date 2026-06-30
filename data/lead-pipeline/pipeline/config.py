"""Pipeline configuration via Pydantic models, loaded from YAML."""

from __future__ import annotations

from typing import Optional

from pydantic import BaseModel, Field


class ThrottleConfig(BaseModel):
    """Rate-limiting settings for a scraper source."""

    min_delay: float = 3.0
    max_concurrent: int = 2


class PaginationConfig(BaseModel):
    """Pagination strategy for a scraper source."""

    type: str = "next_button"  # next_button, url_param, infinite_scroll, none
    selector: Optional[str] = None
    url_param: Optional[str] = None
    max_pages: int = 10


class SelectorMap(BaseModel):
    """CSS/XPath selectors for extracting fields from a source page."""

    lead_container: str
    name: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    company_name: Optional[str] = None
    company_website: Optional[str] = None
    job_title: Optional[str] = None
    location: Optional[str] = None


class SourceConfig(BaseModel):
    """Configuration for a single scrape source."""

    id: str
    name: str
    type: str = "playwright"  # playwright, bs4
    url: str
    schedule: Optional[str] = None  # cron expression
    selectors: SelectorMap
    pagination: PaginationConfig = PaginationConfig()
    throttle: ThrottleConfig = ThrottleConfig()
    enabled: bool = True


class HubSpotConfig(BaseModel):
    """HubSpot CRM connection settings."""

    api_token_env: str = "HUBSPOT_API_TOKEN"


class SalesforceConfig(BaseModel):
    """Salesforce CRM connection settings."""

    username_env: str = "SF_USERNAME"
    password_env: str = "SF_PASSWORD"
    token_env: str = "SF_SECURITY_TOKEN"


class CRMConfig(BaseModel):
    """CRM configuration."""

    primary: str = "hubspot"
    hubspot: HubSpotConfig = HubSpotConfig()
    salesforce: SalesforceConfig = SalesforceConfig()


class MonitoringConfig(BaseModel):
    """Monitoring and alerting configuration."""

    health_port: int = 9100
    log_level: str = "INFO"
    alert_email: Optional[str] = None


class DedupConfig(BaseModel):
    """Deduplication engine settings."""

    fuzzy_threshold_high: float = 92.0
    fuzzy_threshold_medium: float = 75.0
    exact_match_fields: list[str] = Field(default_factory=lambda: ["email", "phone"])
    blocking_keys: list[str] = Field(
        default_factory=lambda: ["email_hash", "phone_hash", "domain_hash", "name_bigram"]
    )


class PipelineConfig(BaseModel):
    """Global pipeline settings."""

    run_id_prefix: str = "pl-"
    data_dir: str = "./data"
    db_path: str = "./db/pipeline.db"
    crm: CRMConfig = CRMConfig()
    dedup: DedupConfig = DedupConfig()
    monitoring: MonitoringConfig = MonitoringConfig()


class SourcesConfig(BaseModel):
    """Container for all source definitions."""

    sources: list[SourceConfig]


def load_pipeline_config(path: str) -> PipelineConfig:
    """Load pipeline YAML config into Pydantic model."""
    import yaml

    with open(path) as f:
        data = yaml.safe_load(f)
    return PipelineConfig.model_validate(data.get("pipeline", {}))


def load_sources_config(path: str) -> SourcesConfig:
    """Load sources YAML config into Pydantic model."""
    import yaml

    with open(path) as f:
        data = yaml.safe_load(f)
    return SourcesConfig.model_validate(data)