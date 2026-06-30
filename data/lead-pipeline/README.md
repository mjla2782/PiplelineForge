# PipelineForge Lead Pipeline

Automated lead scraping, deduplication, and CRM enrichment for B2B startups.

## Quick Start

```bash
# Install dependencies
pip install .

# Install Playwright browsers
playwright install chromium

# Copy example configs
cp config/sources.example.yaml config/sources.yaml
cp config/pipeline.example.yaml config/pipeline.yaml

# Set credentials
export HUBSPOT_API_TOKEN="..."
export SF_USERNAME="..."
export SF_PASSWORD="..."
export SF_SECURITY_TOKEN="..."

# Run once
python -m pipeline.orchestrator

# Or install as a service
sudo cp deploy/pipeline.service /etc/systemd/system/
sudo systemctl enable --now pipeline.service
```

## Project Structure

```
pipeline/
├── scrapers/       # Web scraping implementations
├── cleaners/       # Data normalisation transforms
├── dedup/          # Deduplication engine
├── crm/            # CRM clients (HubSpot, Salesforce)
└── monitor/        # Health checks & metrics
```

## Configuration

- `config/sources.yaml` — Per-source scraping definitions
- `config/pipeline.yaml` — Global pipeline settings

See the [architecture doc](../lead-pipeline-architecture.md) for full details.