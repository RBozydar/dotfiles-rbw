function normalizeText(value) {
    return String(value === undefined || value === null ? "" : value).trim();
}

function uppercase(value) {
    return normalizeText(value).toUpperCase();
}

function lowercase(value) {
    return normalizeText(value).toLowerCase();
}

function normalizeLimit(value, fallback) {
    const parsed = Number(value);
    if (!Number.isInteger(parsed) || parsed <= 0) return Number(fallback);
    if (parsed > 120) return 120;
    return parsed;
}

function isCurrencyCode(value) {
    return /^[A-Z]{3}$/.test(String(value || ""));
}

function parseRate(value) {
    const parsed = Number(value);
    if (!Number.isFinite(parsed) || parsed <= 0) return NaN;
    return parsed;
}

function normalizeRates(rawRates) {
    const source =
        rawRates && typeof rawRates === "object" && !Array.isArray(rawRates) ? rawRates : {};
    const rates = {
        EUR: 1,
    };

    for (const rawCode in source) {
        const code = uppercase(rawCode);
        if (!isCurrencyCode(code)) continue;
        const parsed = parseRate(source[rawCode]);
        if (!Number.isFinite(parsed)) continue;
        rates[code] = parsed;
    }

    return rates;
}

function rateCount(rates) {
    const source = rates && typeof rates === "object" && !Array.isArray(rates) ? rates : {};
    let count = 0;
    for (const _code in source) count += 1;
    return count;
}

function normalizeRatesDocument(rawDocument) {
    const source =
        rawDocument && typeof rawDocument === "object" && !Array.isArray(rawDocument)
            ? rawDocument
            : null;
    if (!source) return null;

    const base = uppercase(source.base || "EUR");
    if (!isCurrencyCode(base)) return null;

    const rates = normalizeRates(source.rates);
    if (base !== "EUR") {
        const baseRate = parseRate(rates[base]);
        if (!Number.isFinite(baseRate)) return null;
    }

    if (rateCount(rates) < 2) return null;

    return {
        kind: "shell.fx.rates",
        schemaVersion: 1,
        provider: lowercase(source.provider || "ecb") || "ecb",
        base: base,
        referenceDate: normalizeText(source.referenceDate || source.date),
        fetchedAt: normalizeText(source.fetchedAt),
        sourceUrl: normalizeText(source.sourceUrl),
        rates: rates,
    };
}

function parseRatesDocumentJson(text) {
    const source = normalizeText(text);
    if (!source) return null;

    try {
        return normalizeRatesDocument(JSON.parse(source));
    } catch (error) {
        return null;
    }
}

function parseAmount(value) {
    const normalized = String(value || "")
        .trim()
        .replace(",", ".");
    if (!normalized) return 1;
    const parsed = Number(normalized);
    if (!Number.isFinite(parsed) || parsed < 0) return NaN;
    return parsed;
}

function parseConversionQuery(rawQuery, ratesDocument) {
    const source = String(rawQuery || "")
        .trim()
        .replace(/\s+/g, " ")
        .replace(/,/g, ".");
    if (!source) return null;

    const rates = ratesDocument && ratesDocument.rates ? ratesDocument.rates : {};
    const patterns = [
        /^([0-9]+(?:\.[0-9]+)?)\s*([A-Za-z]{3})\s*(?:to|in|->|\/|=)\s*([A-Za-z]{3})$/i,
        /^([A-Za-z]{3})\s*(?:to|in|->|\/|=)\s*([A-Za-z]{3})$/i,
        /^([0-9]+(?:\.[0-9]+)?)\s*([A-Za-z]{3})\s+([A-Za-z]{3})$/i,
        /^([A-Za-z]{3})\s+([A-Za-z]{3})$/i,
    ];

    for (let index = 0; index < patterns.length; index += 1) {
        const match = patterns[index].exec(source);
        if (!match) continue;

        const hasAmount = match.length === 4 && /[0-9]/.test(match[1]);
        const amount = hasAmount ? parseAmount(match[1]) : 1;
        const from = uppercase(hasAmount ? match[2] : match[1]);
        const to = uppercase(hasAmount ? match[3] : match[2]);

        if (!Number.isFinite(amount)) return null;
        if (!isCurrencyCode(from) || !isCurrencyCode(to)) return null;
        if (!Number.isFinite(parseRate(rates[from]))) return null;
        if (!Number.isFinite(parseRate(rates[to]))) return null;

        return {
            amount: amount,
            from: from,
            to: to,
            hasAmount: hasAmount,
        };
    }

    return null;
}

function convertAmount(amount, from, to, rates) {
    const normalizedAmount = Number(amount);
    const fromRate = parseRate(rates[from]);
    const toRate = parseRate(rates[to]);
    if (!Number.isFinite(normalizedAmount)) return NaN;
    if (!Number.isFinite(fromRate) || !Number.isFinite(toRate)) return NaN;

    const eurAmount = from === "EUR" ? normalizedAmount : normalizedAmount / fromRate;
    return to === "EUR" ? eurAmount : eurAmount * toRate;
}

function trimTrailingZeros(text) {
    return String(text || "").replace(/(?:\.0+|(\.\d+?)0+)$/, "$1");
}

function formatAmount(value) {
    const numeric = Number(value);
    if (!Number.isFinite(numeric)) return "";

    const absolute = Math.abs(numeric);
    if (absolute === 0) return "0";

    let precision = 4;
    if (absolute >= 1000) precision = 2;
    else if (absolute >= 100) precision = 3;
    else if (absolute < 1) precision = 6;

    return trimTrailingZeros(numeric.toFixed(precision));
}

function subtitleForDocument(document) {
    const provider = lowercase(document.provider || "ecb");
    const label = provider === "ecb" ? "ECB reference rates" : provider.toUpperCase() + " rates";
    const referenceDate = normalizeText(document.referenceDate);
    if (!referenceDate) return label;
    return label + " • " + referenceDate;
}

function createConversionItem(parsedQuery, convertedAmount, unitRate, ratesDocument) {
    const amountLabel = formatAmount(parsedQuery.amount);
    const convertedLabel = formatAmount(convertedAmount);
    const unitLabel = formatAmount(unitRate);
    const from = parsedQuery.from;
    const to = parsedQuery.to;
    const title = amountLabel + " " + from + " = " + convertedLabel + " " + to;
    const subtitle = subtitleForDocument(ratesDocument);
    const detail = "1 " + from + " = " + unitLabel + " " + to;

    return {
        id: "fx:" + from + ":" + to + ":" + amountLabel,
        title: title,
        subtitle: subtitle,
        detail: detail,
        iconName: "x-office-spreadsheet",
        provider: "fx",
        score: parsedQuery.hasAmount ? 1040 : 1000,
        action: {
            type: "clipboard.copy_text",
            targetId: title,
        },
    };
}

function searchFxSnapshot(rawRatesDocument, rawQuery, limit) {
    const document = normalizeRatesDocument(rawRatesDocument);
    if (!document) return [];

    const query = normalizeText(rawQuery);
    if (!query) return [];

    const parsedQuery = parseConversionQuery(query, document);
    if (!parsedQuery) return [];

    const convertedAmount = convertAmount(
        parsedQuery.amount,
        parsedQuery.from,
        parsedQuery.to,
        document.rates,
    );
    const unitRate = convertAmount(1, parsedQuery.from, parsedQuery.to, document.rates);
    if (!Number.isFinite(convertedAmount) || !Number.isFinite(unitRate)) return [];

    const results = [createConversionItem(parsedQuery, convertedAmount, unitRate, document)];
    const maxResults = normalizeLimit(limit, 4);
    if (results.length <= maxResults) return results;
    return results.slice(0, maxResults);
}
