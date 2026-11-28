import { LuauState } from 'luau-web';
import { readFile } from 'node:fs/promises';
import { root, readModules, loader } from './modules.mjs';
const state = await LuauState.createAsync();
const dist = await readFile(root + 'dist/Optic.plugin.luau', 'utf8');
let src = dist; while (src.length < 250 * 1024) src += '\n' + dist; src = src.slice(0, 250 * 1024);
const fn = state.loadstring(loader(await readModules()) + `
local S = __require(__root.Scanner)
local L = __require(__root.Lexer)
local src = ...
local t = os.clock()
local n = 0
for i = 1, 3 do n = #S.scan(src, "Big", 500) end
local scan = (os.clock() - t) / 3
t = os.clock()
local tokens = L.tokens(src)
local lex = os.clock() - t
local masked = L.mask(src)
local h = 0
for i, tk in tokens do h = (h * 31 + #tk.value * 7 + tk.line + string.byte(tk.value)) % 1000000007 end
return scan, lex, n, #tokens, #masked == #src, h, masked == (function() return masked end)()`, 'b', true);
const r = await fn(src);
console.log(`scan ${(r[0] * 1000).toFixed(0)} ms · tokens ${(r[1] * 1000).toFixed(0)} ms · findings ${r[2]} · tokens ${r[3]} · lengthPreserved ${r[4]} · hash ${r[5]}`);
state.destroy();
