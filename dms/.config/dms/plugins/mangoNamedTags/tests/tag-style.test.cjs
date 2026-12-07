const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const test = require("node:test");
const context = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, "../TagStyle.js"), "utf8"), context);
const { normalize, presentation } = context;
const plain = x => JSON.parse(JSON.stringify(x));

test("default appearance follows the theme and uses solid active tags", () => {
    const s = normalize(null);
    assert.equal(s.activeStyle, "solid");
    assert.equal(s.emptyOpacity, 1);
    assert.equal(s.primaryOverride, "");
    assert.equal(s.surfaceOverride, "");
    assert.equal(s.secondaryOverride, "");
    assert.equal(s.fontSize, 0);
});
test("active tag uses primary background and surface text/border even without clients", () => {
    assert.deepEqual(plain(presentation({active:true}, "solid")), {
        fill:"primary", text:"surface", border:"surface", outline:true, underline:false, empty:false
    });
});
test("occupied inactive tag uses surface background and primary text/border", () => {
    assert.deepEqual(plain(presentation({occupied:true}, "solid")), {
        fill:"surface", text:"primary", border:"primary", outline:true, underline:false, empty:false
    });
});
test("empty tag has secondary text and no outline", () => {
    assert.deepEqual(plain(presentation({}, "solid")), {
        fill:"surface", text:"secondary", border:"primary", outline:false, underline:false, empty:true
    });
});
test("urgent tags are distinct without compromising active tag contrast", () => {
    const active = presentation({active:true,urgent:true}, "solid");
    assert.equal(active.text, "surface");
    assert.equal(active.border, "error");
    const inactive = presentation({urgent:true}, "solid");
    assert.equal(inactive.text, "error");
    assert.equal(inactive.border, "error");
    assert.equal(inactive.outline, true);
    assert.equal(inactive.empty, false);
});
test("alternative active styles preserve nonactive styles", () => {
    for (const style of ["outline","underline","text"]) {
        const active = presentation({active:true}, style);
        assert.equal(active.fill, "surface");
        assert.equal(active.text, "primary");
        assert.equal(active.outline, style === "outline");
        assert.equal(active.underline, style === "underline");
        assert.deepEqual(plain(presentation({occupied:true},style)), plain(presentation({occupied:true},"solid")));
        assert.deepEqual(plain(presentation({},style)), plain(presentation({},"solid")));
    }
});
test("settings accept valid overrides, clamp numeric values and reject invalid inputs", () => {
    const s = normalize({ activeStyle:"invalid", tagRadius:0, tagPadding:100, tagSpacing:null,
        tagBorderWidth:-5, emptyOpacity:"25", tagFontSize:"", tagFontFamily:"  SpaceMono  ",
        tagPrimary:" #AA00ff ", tagSurface:"not-a-color", tagSecondary:"#123456" });
    assert.equal(s.activeStyle, "solid");
    assert.equal(s.radius, 0);
    assert.equal(s.padding, 20);
    assert.equal(s.spacing, 3);
    assert.equal(s.borderWidth, 0);
    assert.equal(s.emptyOpacity, 0.25);
    assert.equal(s.fontSize, 0);
    assert.equal(s.fontFamily, "SpaceMono");
    assert.equal(s.primaryOverride, "#AA00ff");
    assert.equal(s.surfaceOverride, "");
    assert.equal(s.secondaryOverride, "#123456");
});
