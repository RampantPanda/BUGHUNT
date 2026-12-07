// Pure tag model. Used by QML and by the Node regression tests.
var defaultLabels = "TERM, WEB, CODE, MAIL, CHAT, MEDIA, FILES, VM, MISC";
var maxTagCount = 31;

function parseLabels(value) {
    if (value === undefined || value === null)
        value = defaultLabels;
    var text = String(value).trim();
    if (!text)
        return [];
    // Preserve empty positions so later labels never shift to another tag.
    return text.split(",").slice(0, maxTagCount).map(function (label) {
        return label.trim();
    });
}

function validIndex(value) {
    return typeof value === "number" && Number.isInteger(value)
        && value >= 0 && value < maxTagCount;
}

function build(output, labels, hideEmpty, showAll) {
    var records = {};
    var slotCount = 0;
    var visibleCount = 0;
    var activeIndices = [];
    var source = output && Array.isArray(output.tags) ? output.tags : [];
    for (var i = 0; i < source.length; i++) {
        var t = source[i];
        if (!t || !validIndex(t.tag) || records[t.tag])
            continue;
        var index = t.tag;
        // MangoService converts individual tag IDs to zero-based indices but
        // exposes raw activeTags directly from Mango IPC (one-based on some
        // versions). Mixing those indices falsely highlights the next tag.
        // Use normalized per-tag state; older versions used state 2 for
        // urgent even when active, in which case focused retains activity.
        var active = t.state === 1
            || (t.state !== 0 && t.focused === true);
        var urgent = typeof t.urgent === "boolean" ? t.urgent : t.state === 2;
        var clients = Number(t.clients);
        clients = Number.isFinite(clients) ? Math.max(0, Math.floor(clients)) : 0;
        var occupied = clients > 0;
        var visible = active || urgent || occupied
            || (!hideEmpty && (showAll || labels.length === 0 || index < labels.length));
        records[index] = {
            index: index,
            label: labels[index] || String(index + 1),
            active: active,
            urgent: urgent,
            occupied: occupied,
            clients: clients,
            visible: visible
        };
        if (active)
            activeIndices.push(index);
        if (visible)
            visibleCount++;
        slotCount = Math.max(slotCount, index + 1);
    }
    activeIndices.sort(function (a, b) { return a - b; });
    return { records: records, slotCount: slotCount, visibleCount: visibleCount,
        activeIndices: activeIndices };
}

function selectOutput(screen, activeOutput, followFocused) {
    return followFocused ? (activeOutput || screen || "") : (screen || activeOutput || "");
}

// Build explicit monitor dispatches only when native focused-monitor
// activation cannot safely target the selected monitor.
function action(model, index, toggle, output, activeOutput) {
    if (!validIndex(index) || !model.records[index] || !output)
        return null;
    if (toggle && model.activeIndices.length === 1 && model.activeIndices[0] === index)
        return null; // Mango must retain a view of at least one tag.
    if (output === activeOutput)
        return { type: toggle ? "toggle" : "switch", index: index, output: output };

    // Monitor names are passed as a single IPC argument, never to a shell.
    if (!/^[A-Za-z0-9_.-]+$/.test(output))
        return null;
    var indices = [index];
    if (toggle) {
        // We cannot toggle another output atomically via the legacy service.
        // Use its observed tagset, but never guess if the state is unknown.
        if (!model.activeIndices.length)
            return null;
        indices = model.activeIndices.filter(function (t) { return t !== index; });
        if (model.activeIndices.indexOf(index) === -1)
            indices.push(index);
        if (!indices.length)
            return null;
        indices.sort(function (a, b) { return a - b; });
    }
    var mask = indices.map(function (t) { return String(t + 1); }).join("|");
    return { type: "cross", command: ["mmsg", "dispatch", "viewcrossmon," + mask + "," + output] };
}
