// Run from the repo root with Node and luau-web 1.5.1 available.
import { readFileSync } from "node:fs";
import { LuauState } from "luau-web";

const read = path => readFileSync(path, "utf8");
const vm = await LuauState.createAsync();
const hud = "src/client/RupiahHud.client.luau";
vm.loadstring(read(hud), hud, true);
const suite = read("tests/Economy.luau")
    .replace("-- RUPIAH", () => read("src/shared/Rupiah.luau"))
    .replace("-- SERVICE", () => read("src/server/EconomyService.luau"))
    .replace("-- SHOP", () => read("src/server/GlassesShop.luau"))
    .replace("-- SALARY", () => read("src/server/Economy.server.luau"));
await vm.loadstring(suite, "Economy", true)();
console.log("Economy tests passed");
