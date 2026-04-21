import "../system/adapters/search/fx-rates-model.js" as FxRatesModel
import QtQuick 2.15
import QtTest 1.3

TestCase {
    function sampleDocument() {
        return {
            kind: "shell.fx.rates",
            schemaVersion: 1,
            provider: "ecb",
            base: "EUR",
            referenceDate: "2026-04-21",
            fetchedAt: "2026-04-21T08:00:00Z",
            sourceUrl: "https://example.test/rates.xml",
            rates: {
                EUR: 1,
                USD: 1.1,
                PLN: 4.3,
                GBP: 0.86
            }
        };
    }

    function test_parseRatesDocumentJson_accepts_valid_payload() {
        const parsed = FxRatesModel.parseRatesDocumentJson(JSON.stringify(sampleDocument()));

        verify(parsed !== null);
        compare(parsed.kind, "shell.fx.rates");
        compare(parsed.base, "EUR");
        compare(parsed.referenceDate, "2026-04-21");
        compare(parsed.rates.PLN, 4.3);
    }

    function test_searchFxSnapshot_supports_amount_query() {
        const results = FxRatesModel.searchFxSnapshot(sampleDocument(), "5 PLN to EUR", 4);

        compare(results.length, 1);
        compare(results[0].provider, "fx");
        verify(String(results[0].title).indexOf("5 PLN =") === 0);
        compare(results[0].action.type, "clipboard.copy_text");
    }

    function test_searchFxSnapshot_supports_pair_query_without_amount() {
        const results = FxRatesModel.searchFxSnapshot(sampleDocument(), "usd to pln", 4);

        compare(results.length, 1);
        verify(String(results[0].title).indexOf("1 USD =") === 0);
        verify(String(results[0].detail).indexOf("1 USD =") === 0);
    }

    function test_searchFxSnapshot_returns_empty_for_unknown_currency() {
        const results = FxRatesModel.searchFxSnapshot(sampleDocument(), "5 AAA to EUR", 4);

        compare(results.length, 0);
    }

    name: "FxRatesModelSlice"
}
