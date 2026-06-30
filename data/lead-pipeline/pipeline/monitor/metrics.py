"""Simple metrics tracking using structlog."""

from __future__ import annotations

import logging
import time
from contextlib import contextmanager
from dataclasses import dataclass, field
from typing import Optional

logger = logging.getLogger(__name__)


@dataclass
class MetricTracker:
    """Collects counters and gauges for a pipeline run."""

    run_id: str
    source_id: str
    counters: dict[str, int] = field(default_factory=dict)
    _phases: dict[str, float] = field(default_factory=dict)

    def increment(self, name: str, value: int = 1) -> None:
        self.counters[name] = self.counters.get(name, 0) + value

    def set_metric(self, name: str, value: int) -> None:
        """Set a metric to an absolute value (overwrites any prior value)."""
        self.counters[name] = value

    @contextmanager
    def phase_timer(self, phase_name: str):
        """Time a pipeline phase and log start/end."""
        start = time.time()
        logger.info("Phase starting: %s [run=%s]", phase_name, self.run_id)
        try:
            yield
        finally:
            duration = time.time() - start
            self._phases[phase_name] = round(duration, 2)
            logger.info(
                "Phase completed: %s [run=%s, duration=%.2fs]",
                phase_name,
                self.run_id,
                duration,
            )

    def log_summary(self) -> dict:
        """Log and return a summary dict of the run."""
        summary = {
            "run_id": self.run_id,
            "source_id": self.source_id,
            "counters": dict(self.counters),
            "phases": dict(self._phases),
        }
        logger.info("Run summary: %s", summary)
        return summary