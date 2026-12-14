// Package existing local PNGs into the review HTML without changing its draft schema.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const target = path.join(__dirname, 'UI元素修改意见表.html');
const text = fs.readFileSync(target, 'utf8');
const script = text.match(/<script>\s*([\s\S]*?)<\/script>/)[1];
new vm.Script(script);
const references = vm.runInNewContext(script.match(/const references=(\[.*?\]);/)[1]);
const payload = {};
for (const [, file] of references) {
  assert.equal(path.basename(file), file);
  const buffer = fs.readFileSync(path.resolve(__dirname, '../../artifacts/game', file));
  assert.equal(buffer.subarray(0, 8).toString('hex'), '89504e470d0a1a0a');
  payload[file] = 'data:image/png;base64,' + buffer.toString('base64');
}
const pattern = /(<script id="embedded-screenshots" type="application\/json">)[\s\S]*?(<\/script>)/;
assert(pattern.test(text));
assert.equal(Object.keys(payload).length, 12);
const result = text.replace(pattern, (_, begin, end) => begin + JSON.stringify(payload) + end);
fs.writeFileSync(target, result, 'utf8');
console.log(`Embedded ${references.length} verified PNG images. HTML ${(Buffer.byteLength(result) / 1024 / 1024).toFixed(2)} MiB. JavaScript syntax valid.`);
