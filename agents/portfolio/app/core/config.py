"""Fund data file loading and validation."""

import os
from pathlib import Path
from typing import Literal

from pydantic import BaseModel, Field, model_validator

from app.models.request import TenureBand

DEFAULT_DATA_FILE = Path(__file__).resolve().parents[4] / "data" / "funds.json"
AssetClass = Literal["mutual_funds", "etfs", "debt_funds", "cash"]
CATEGORIES: dict[AssetClass, str] = {
    "mutual_funds": "Mutual fund",
    "etfs": "ETF",
    "debt_funds": "Debt fund",
    "cash": "Cash buffer",
}


class Instrument(BaseModel):
    name: str = Field(min_length=1)
    asset_class: AssetClass
    tenure_bands: list[TenureBand] = Field(min_length=1)
    about: str = Field(min_length=1)


class FundData(BaseModel):
    data_status: str = Field(min_length=1)
    instruments: list[Instrument]

    @model_validator(mode="after")
    def check_coverage(self) -> "FundData":
        for asset_class in CATEGORIES:
            for band in ("short", "medium", "long", "very_long"):
                if not self.matching(asset_class, band):
                    raise ValueError(f"no {asset_class} instrument for {band} tenure")
        return self

    def matching(self, asset_class: AssetClass, band: TenureBand) -> list[Instrument]:
        return [item for item in self.instruments if item.asset_class == asset_class and band in item.tenure_bands]


def load_funds() -> FundData:
    """Read the data file on every request, so edits apply without a restart."""
    path = Path(os.getenv("PORTFOLIO_DATA_FILE") or DEFAULT_DATA_FILE)
    return FundData.model_validate_json(path.read_bytes())
