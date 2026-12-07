// Pure presentation logic, separate from the live DMS theme bindings.
function bounded(value, fallback, min, max) {
    if (typeof value !== "number" && (typeof value !== "string" || !value.trim()))
        return fallback;
    const n = Number(value);
    return Number.isFinite(n) ? Math.max(min, Math.min(max, Math.round(n))) : fallback;
}

function hex(value) {
    return typeof value === "string" && /^#[0-9a-f]{6}$/i.test(value.trim()) ? value.trim() : "";
}

function normalize(data) {
    const d = data || {};
    return {
        activeStyle: ["solid", "outline", "underline", "text"].indexOf(d.activeStyle) >= 0 ? d.activeStyle : "solid",
        radius: bounded(d.tagRadius, 6, 0, 16),
        spacing: bounded(d.tagSpacing, 3, 0, 12),
        padding: bounded(d.tagPadding, 7, 0, 20),
        borderWidth: bounded(d.tagBorderWidth, 1, 0, 3),
        emptyOpacity: bounded(d.emptyOpacity, 100, 10, 100) / 100,
        fontSize: bounded(d.tagFontSize, 0, 0, 24),
        fontFamily: typeof d.tagFontFamily === "string" ? d.tagFontFamily.trim() : "",
        primaryOverride: hex(d.tagPrimary),
        surfaceOverride: hex(d.tagSurface),
        secondaryOverride: hex(d.tagSecondary)
    };
}

function presentation(tag, activeStyle) {
    const t = tag || {};
    const solid = t.active && activeStyle === "solid";
    const urgent = !!t.urgent;
    return {
        fill: solid ? "primary" : "surface",
        text: solid ? "surface" : urgent ? "error" : t.active || t.occupied ? "primary" : "secondary",
        border: urgent ? "error" : solid ? "surface" : "primary",
        outline: urgent || (t.active ? solid || activeStyle === "outline" : !!t.occupied),
        underline: !!t.active && activeStyle === "underline",
        empty: !t.active && !t.occupied && !urgent
    };
}
