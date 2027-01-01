#!/usr/bin/env python3
"""Fetch ECB daily FX rates and print a normalized JSON document."""

from __future__ import annotations

import argparse
import json
import re
import sys
from datetime import UTC, datetime
from decimal import Decimal, InvalidOperation
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen
from xml.etree import ElementTree

DEFAULT_URL = "https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml"
DEFAULT_TIMEOUT_SECONDS = 15.0
USER_AGENT = "rbw-shell-fx/1.0"
ECB_NAMESPACE = "http://www.ecb.int/vocabulary/2002-08-01/eurofxref"


class FxRatesError(RuntimeError):
    """Raised when rates cannot be fetched or parsed."""


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Fetch ECB daily FX rates and emit normalized JSON."
    )
    parser.add_argument("--url", default=DEFAULT_URL, help="ECB XML feed URL.")
    parser.add_argument(
        "--timeout",
        type=float,
        default=DEFAULT_TIMEOUT_SECONDS,
        help="HTTP timeout in seconds.",
    )
    parser.add_argument(
        "--pretty",
        action="store_true",
        help="Pretty-print output JSON.",
    )
    return parser.parse_args()


def fetch_xml(url: str, timeout_seconds: float) -> bytes:
    request = Request(
        url=url,
        headers={
            "Accept": "application/xml,text/xml;q=0.9,*/*;q=0.1",
            "User-Agent": USER_AGENT,
        },
        method="GET",
    )
    try:
        with urlopen(request, timeout=timeout_seconds) as response:
            payload: bytes = response.read()
            return payload
    except HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")
        raise FxRatesError(f"HTTP {exc.code} while requesting {url}: {detail}") from exc
    except URLError as exc:
        raise FxRatesError(f"Network error while requesting {url}: {exc.reason}") from exc


def parse_decimal_rate(value: str) -> Decimal:
    normalized = str(value).strip().replace(",", ".")
    try:
        rate = Decimal(normalized)
    except InvalidOperation as exc:
        raise FxRatesError(f"Invalid rate value: {value}") from exc
    if rate <= 0:
        raise FxRatesError(f"Rate must be positive: {value}")
    return rate


def parse_rates(xml_payload: bytes) -> tuple[str, dict[str, float]]:
    try:
        root = ElementTree.fromstring(xml_payload)
    except ElementTree.ParseError as exc:
        raise FxRatesError("ECB response is not valid XML") from exc

    date_cube = root.find(f".//{{{ECB_NAMESPACE}}}Cube[@time]")
    if date_cube is None:
        raise FxRatesError("ECB XML does not contain a dated rate cube")

    reference_date = str(date_cube.attrib.get("time", "")).strip()
    if not re.match(r"^\d{4}-\d{2}-\d{2}$", reference_date):
        raise FxRatesError("ECB XML contains an invalid reference date")

    rates: dict[str, float] = {"EUR": 1.0}
    for currency_cube in date_cube.findall(f"{{{ECB_NAMESPACE}}}Cube"):
        currency = str(currency_cube.attrib.get("currency", "")).strip().upper()
        if not re.match(r"^[A-Z]{3}$", currency):
            continue

        raw_rate = currency_cube.attrib.get("rate")
        if raw_rate is None:
            continue
        rates[currency] = float(parse_decimal_rate(str(raw_rate)))

    if len(rates) <= 1:
        raise FxRatesError("ECB XML did not include any non-EUR rates")

    return reference_date, rates


def build_document(source_url: str, reference_date: str, rates: dict[str, float]) -> dict[str, Any]:
    return {
        "kind": "shell.fx.rates",
        "schemaVersion": 1,
        "provider": "ecb",
        "base": "EUR",
        "referenceDate": reference_date,
        "fetchedAt": datetime.now(UTC).isoformat().replace("+00:00", "Z"),
        "sourceUrl": source_url,
        "rates": rates,
    }


def main() -> int:
    args = parse_args()

    try:
        xml_payload = fetch_xml(args.url, timeout_seconds=float(args.timeout))
        reference_date, rates = parse_rates(xml_payload)
        document = build_document(args.url, reference_date, rates)
    except FxRatesError as exc:
        print(str(exc), file=sys.stderr)
        return 1
    except Exception as exc:  # defensive catch to avoid noisy QML process failures
        print(f"Unexpected FX rates error: {exc}", file=sys.stderr)
        return 1

    if args.pretty:
        print(json.dumps(document, indent=2, sort_keys=True))
    else:
        print(json.dumps(document, separators=(",", ":")))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
