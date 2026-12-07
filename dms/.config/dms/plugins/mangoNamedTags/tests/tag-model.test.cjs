const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const test = require("node:test");
const context = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, "../TagModel.js"), "utf8"), context);
const { parseLabels, build, action, selectOutput } = context;
const plain = x => JSON.parse(JSON.stringify(x));
const labels = ["TERM", "WEB", "CODE"];
const output = {
    activeTags: [1, 2],
    tags: [
        { tag: 0, state: 1, clients: 0, focused: true },
        { tag: 1, state: 1, clients: 1, urgent: true },
        { tag: 2, state: 0, clients: 4 },
        { tag: 3, state: 0, clients: 0 },
        { tag: 4, state: 2, clients: 0 },
        { tag: 5, state: 0, clients: 0 }
    ]
};

test("default labels and blank slots retain tag numbering", () => {
    assert.equal(parseLabels(undefined)[0], "TERM");
    assert.deepEqual(plain(parseLabels("WEB, , CODE, 🖥")), ["WEB", "", "CODE", "🖥"]);
    assert.deepEqual(plain(parseLabels("  ")), []);
    assert.equal(parseLabels(Array(35).fill("x").join(",")).length, 31);
});
test("named slots, occupied and urgent tags, active+urgent tags", () => {
    const m = build(output, labels, false, false);
    assert.equal(m.slotCount, 6);
    assert.equal(m.visibleCount, 4);
    assert.ok(m.records[1].active && m.records[1].urgent);
    assert.equal(m.records[2].clients, 4);
    assert.equal(m.records[4].label, "5");
    assert.equal(m.records[4].visible, true);
    assert.equal(m.records[3].visible, false);
});
test("hide empty takes priority over all and shows existing active/urgent tags", () => {
    let m = build(output, Array(6).fill("label"), true, true);
    assert.equal(m.visibleCount, 4);
    assert.equal(m.records[3].visible, false);
    m = build(output, labels, false, true);
    assert.equal(m.visibleCount, 6);
});
test("empty labels display all real tags numerically", () => {
    const m = build(output, [], false, false);
    assert.equal(m.visibleCount, 6);
    assert.equal(m.records[0].label, "1");
});
test("blank entry falls back to number without shifting later labels", () => {
    const m = build(output, ["A", "", "C"], false, false);
    assert.equal(m.records[1].label, "2");
    assert.equal(m.records[2].label, "C");
});
test("zero-based coordinates, sparse and invalid inventories", () => {
    const m = build({tags: [null, {tag: -1}, {tag: 31}, {tag: 30, clients: 1}, {tag: 30}, {tag: "2"}]}, [], false, false);
    assert.equal(m.slotCount, 31);
    assert.equal(m.visibleCount, 1);
    assert.equal(m.records[30].label, "31");
    assert.equal(m.records[0], undefined);
});
test("no state returns empty model", () => {
    assert.equal(build(null, labels, false, false).slotCount, 0);
    assert.equal(action(build({}, labels, false, false), 0, false, "DP-1", "DP-1"), null);
});
test("legacy active+urgent and urgent flag precedence", () => {
    const m = build({activeTags: [1], tags: [{tag: 0, state: 2, focused: true}, {tag: 1, state: 2, urgent: false}]}, labels, false, false);
    assert.ok(m.records[0].urgent && m.records[0].active);
    assert.equal(m.records[1].urgent, false);
});
test("local and follow-focus monitor selection", () => {
    assert.equal(selectOutput("DP-1", "DP-2", false), "DP-1");
    assert.equal(selectOutput("DP-1", "DP-2", true), "DP-2");
    assert.equal(selectOutput("", "DP-2", false), "DP-2");
    assert.equal(selectOutput("DP-1", "", true), "DP-1");
});
test("native click and toggle requests preserve zero-based IDs", () => {
    const m = build(output, labels, false, false);
    assert.deepEqual(plain(action(m, 2, false, "DP-1", "DP-1")), {type: "switch", index: 2, output: "DP-1"});
    assert.deepEqual(plain(action(m, 2, true, "DP-1", "DP-1")), {type: "toggle", index: 2, output: "DP-1"});
});
test("cross-monitor click and toggle use one-based masks and explicit targets", () => {
    const m = build(output, labels, false, false);
    assert.deepEqual(plain(action(m, 2, false, "DP-2", "DP-1")).command, ["mmsg", "dispatch", "viewcrossmon,3,DP-2"]);
    assert.deepEqual(plain(action(m, 2, true, "DP-2", "DP-1")).command, ["mmsg", "dispatch", "viewcrossmon,1|2|3,DP-2"]);
    assert.deepEqual(plain(action(m, 0, true, "DP-2", "DP-1")).command, ["mmsg", "dispatch", "viewcrossmon,2,DP-2"]);
});
test("guard last active tag, missing focus and malformed monitor", () => {
    const m = build({tags: [{tag: 0, state: 1}, {tag: 1}]}, labels, false, false);
    assert.equal(action(m, 0, true, "DP-2", "DP-1"), null);
    assert.equal(action(m, 0, true, "DP-1", "DP-1"), null);
    assert.equal(action(m, 2, false, "DP-2", "DP-1"), null);
    assert.equal(action(m, 1, false, "DP-2,anything", "DP-1"), null);
    const unknown = build({tags: [{tag: 0}]}, labels, false, false);
    assert.equal(action(unknown, 0, true, "DP-2", "DP-1"), null);
});
test("tag count remains fixed when focus changes", () => {
    const first = build(output, labels, true, false);
    const second = build({...output, activeTags: [3], tags: output.tags.map(t=>({...t,state:t.tag===3?1:0,focused:false}))}, labels, true, false);
    assert.equal(first.slotCount, second.slotCount);
    assert.ok(second.records[3].active);
});

test("screenshot regression: BRWS active, TEXT empty, PICS occupied, remaining tags empty", () => {
    const names = ["BRWS", "TEXT", "PICS", "FILE", "TERM", "MAIL", "CHAT", "MSIC", "VDEO"];
    const state = { activeTags: [1], tags: names.map((_, i) => ({
        tag: i, state: i === 0 ? 1 : 0, focused: i === 0, clients: i === 0 || i === 2 ? 1 : 0
    })) };
    const model = build(state, names, false, false);
    assert.deepEqual(plain(model.activeIndices), [0]);
    assert.equal(model.records[1].active, false);
    assert.equal(model.records[1].occupied, false);
    assert.equal(model.records[2].active, false);
    assert.equal(model.records[2].occupied, true);
    assert.ok(names.slice(3).every((_, i) => !model.records[i + 3].active && !model.records[i + 3].occupied));
    assert.equal(build(state, names, true, false).visibleCount, 2);
    assert.equal(action(model, 0, true, "DP-1", "DP-1"), null);
    assert.deepEqual(plain(action(model, 1, true, "DP-2", "DP-1")).command, ["mmsg", "dispatch", "viewcrossmon,1|2,DP-2"]);
});

test("explicit inactive state wins over conflicting raw active tags or focus", () => {
    const m = build({activeTags: [0, 1, 2, 3], tags: [
        { tag: 0, state: 0, focused: true },
        { tag: 1, state: 1, focused: false },
        { tag: 2, state: 2, focused: true },
        { tag: 3, state: 0, focused: false }
    ]}, labels, false, false);
    assert.deepEqual(plain(m.activeIndices), [1, 2]);
    assert.equal(m.records[0].active, false);
    assert.equal(m.records[3].active, false);
});
