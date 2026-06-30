"""Pipeline orchestrator — schedules and runs scrape → clean → dedup → enrich → CRM cycles."""

from __future__ import annotations

import asyncio
import logging
import os
import sys
import threading
from datetime import datetime

from apscheduler.schedulers.asyncio import AsyncIOScheduler
from apscheduler.triggers.cron import CronTrigger
from apscheduler.triggers.interval import IntervalTrigger

from pipeline.config import load_pipeline_config, load_sources_config, SourceConfig
from pipeline.db import init_db
from pipeline.scheduling import run_pipeline_for_source

logger = logging.getLogger(__name__)


def setup_logging(level: str = "INFO") -> None:
    """Configure structured logging."""
    logging.basicConfig(
        level=getattr(logging, level.upper(), logging.INFO),
        format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
        datefmt="%Y-%m-%dT%H:%M:%S",
    )


async def main():
    """Main entry point. Loads config, schedules jobs, starts health server."""

    # Determine config paths
    config_dir = os.environ.get("PIPELINE_CONFIG_DIR", "./config")
    pipeline_config_path = os.path.join(config_dir, "pipeline.yaml")
    sources_config_path = os.path.join(config_dir, "sources.yaml")

    # Use example configs if real ones don't exist
    if not os.path.exists(pipeline_config_path):
        pipeline_config_path = os.path.join(config_dir, "pipeline.example.yaml")
    if not os.path.exists(sources_config_path):
        sources_config_path = os.path.join(config_dir, "sources.example.yaml")

    # Load configuration
    pipeline_cfg = load_pipeline_config(pipeline_config_path)
    sources_cfg = load_sources_config(sources_config_path)

    setup_logging(pipeline_cfg.monitoring.log_level)
    logger.info("PipelineForge Lead Pipeline starting")

    # Initialise database
    db = init_db(pipeline_cfg.db_path)

    # Start health server in background thread
    from pipeline.monitor.health_server import HealthServer

    health_server = HealthServer(port=pipeline_cfg.monitoring.health_port)
    health_thread = threading.Thread(target=health_server.serve, daemon=True)
    health_thread.start()
    logger.info("Health server started on port %d", pipeline_cfg.monitoring.health_port)

    # Schedule enabled sources
    scheduler = AsyncIOScheduler()
    enabled_sources = [s for s in sources_cfg.sources if s.enabled]

    if not enabled_sources:
        logger.warning("No enabled sources found. Add sources to config/sources.yaml")

    for source in enabled_sources:
        if source.schedule:
            trigger = CronTrigger.from_crontab(source.schedule)
            scheduler.add_job(
                run_pipeline_for_source,
                trigger=trigger,
                args=[source, pipeline_cfg],
                id=f"source_{source.id}",
                name=f"Scrape {source.name}",
                replace_existing=True,
            )
            logger.info(
                "Scheduled source '%s' (%s) with cron: %s",
                source.name, source.id, source.schedule,
            )
        else:
            logger.info(
                "Source '%s' (%s) has no schedule — skipping auto-schedule",
                source.name, source.id,
            )

    scheduler.start()
    logger.info("Scheduler started with %d enabled source(s)", len(enabled_sources))

    # Run once immediately for any source without a schedule
    for source in enabled_sources:
        if not source.schedule:
            logger.info("Running unscheduled source '%s' immediately", source.id)
            await run_pipeline_for_source(source, pipeline_cfg)

    # Keep alive
    try:
        while True:
            await asyncio.sleep(60)
    except KeyboardInterrupt:
        logger.info("Shutting down...")
        scheduler.shutdown()
        health_server.stop()
        db.close()


if __name__ == "__main__":
    asyncio.run(main())