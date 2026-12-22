// pptxgenjs writes Office's default color scheme into ppt/theme/theme1.xml, so scheme colors
// (pres.SchemeColor.accent1, ...) would render as Office blue and orange. This rewrites the
// scheme with the deck's own twelve colors after pres.writeFile().
const fs = require("fs");
const JSZip = require(require.resolve("jszip", { paths: [require.resolve("pptxgenjs")] }));

const SLOTS = ["dk1", "lt1", "dk2", "lt2", "accent1", "accent2", "accent3", "accent4", "accent5", "accent6", "hlink", "folHlink"];

async function applyTheme(file, { name, colors }) {
  const zip = await JSZip.loadAsync(fs.readFileSync(file));
  const path = "ppt/theme/theme1.xml";
  let xml = await zip.file(path).async("string");

  const body = SLOTS.map((k) => {
    if (!/^[0-9A-Fa-f]{6}$/.test(colors[k] || "")) throw new Error(`theme color ${k} must be 6 hex digits`);
    return `<a:${k}><a:srgbClr val="${colors[k].toUpperCase()}"/></a:${k}>`;
  }).join("");
  const scheme = `<a:clrScheme name="${name}">${body}</a:clrScheme>`;
  if (!/<a:clrScheme[\s\S]*?<\/a:clrScheme>/.test(xml)) throw new Error("no color scheme in theme1.xml");
  xml = xml.replace(/<a:clrScheme[\s\S]*?<\/a:clrScheme>/, scheme);
  zip.file(path, xml);

  // pptxgenjs can write <c:crossesAt val="autoZero"/>, which PowerPoint flags for repair
  for (const f of Object.keys(zip.files).filter((p) => /^ppt\/charts\/chart\d+\.xml$/.test(p))) {
    const c = await zip.file(f).async("string");
    if (c.includes('<c:crossesAt val="autoZero"/>')) zip.file(f, c.split('<c:crossesAt val="autoZero"/>').join('<c:crosses val="autoZero"/>'));
  }

  fs.writeFileSync(file, await zip.generateAsync({ type: "nodebuffer", compression: "DEFLATE" }));
}

module.exports = { applyTheme };
